import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/auth/data/identity_repository.dart';
import 'package:gr8_app/features/auth/domain/identity.dart';

final class TestVault implements RefreshVault {
  String? token;
  bool failClear = false;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String refreshToken) async {
    token = refreshToken;
  }

  @override
  Future<void> clear() async {
    if (failClear) throw StateError('Storage unavailable');
    token = null;
  }
}

final class TestGateway implements IdentityGateway {
  TestGateway(this.now);

  DateTime now;
  int refreshes = 0;
  bool failRefresh = false;
  bool denyCurrent = false;
  bool failRevoke = false;
  bool wrongPrincipal = false;
  RevocationMode? revoked;
  Completer<void>? refreshBarrier;
  void Function()? onRefresh;

  SessionIdentity get identity => SessionIdentity(
    accountId: 'account',
    sessionId: 'session',
    deviceId: 'device',
    expiresAt: now.add(const Duration(days: 1)),
  );

  SessionCredentials credentials(String letter) => SessionCredentials(
    identity: identity,
    accessToken: 'access-$letter',
    refreshToken: List.filled(43, letter).join(),
    accessExpiresAt: now.add(const Duration(minutes: 5)),
  );

  @override
  Future<ChallengeTicket> requestChallenge(AuthIntent intent) async =>
      ChallengeTicket(
        id: 'challenge',
        intent: intent,
        expiresAt: now.add(const Duration(minutes: 5)),
      );

  @override
  Future<SessionCredentials> verifyChallenge(
    ChallengeTicket ticket,
    String code,
  ) async => credentials('a');

  @override
  Future<SessionCredentials> refresh(String refreshToken) async {
    refreshes++;
    onRefresh?.call();
    await refreshBarrier?.future;
    if (failRefresh) throw const IdentityFailure(IdentityError.unavailable);
    return credentials('b');
  }

  @override
  Future<SessionIdentity> current(String accessToken) async {
    if (denyCurrent) throw const IdentityFailure(IdentityError.denied);
    if (wrongPrincipal) {
      return SessionIdentity(
        accountId: 'other',
        sessionId: 'session',
        deviceId: 'device',
        expiresAt: identity.expiresAt,
      );
    }
    return identity;
  }

  @override
  Future<DeviceSessions> listSessions(String accessToken) async =>
      DeviceSessions(sessions: const [], truncated: false);

  @override
  Future<void> revoke(
    String accessToken,
    RevocationMode mode, {
    String? target,
  }) async {
    if (failRevoke) throw const IdentityFailure(IdentityError.unavailable);
    revoked = mode;
  }
}

Matcher failure(IdentityError kind) => isA<IdentityFailure>().having(
  (error) => error.kind,
  'kind',
  kind,
);

void main() {
  late TestVault vault;
  late TestGateway gateway;
  late IdentityRepository repository;
  late AuthIntent intent;

  setUp(() {
    gateway = TestGateway(DateTime.utc(2026, 12, 7));
    vault = TestVault();
    repository = IdentityRepository(
      gateway: gateway,
      vault: vault,
      now: () => gateway.now,
    );
    intent = AuthIntent(
      channel: ContactChannel.email,
      address: 'learner@example.invalid',
      purpose: AuthPurpose.login,
    );
  });

  Future<void> signIn() async {
    final ticket = await repository.requestChallenge(intent);
    await repository.verifyChallenge(ticket, '123456');
  }

  test('verifies a session before persisting refresh material', () async {
    await signIn();
    expect(repository.identity?.accountId, 'account');
    expect(vault.token, List.filled(43, 'a').join());
  });

  test('rejects invalid OTP and superseded challenges', () async {
    final first = await repository.requestChallenge(intent);
    final second = await repository.requestChallenge(intent);
    await expectLater(
      repository.verifyChallenge(first, '123456'),
      throwsA(failure(IdentityError.denied)),
    );
    await expectLater(
      repository.verifyChallenge(second, '12345'),
      throwsA(failure(IdentityError.invalidInput)),
    );
    expect(vault.token, isNull);
  });

  test('does not verify an expired challenge', () async {
    final ticket = await repository.requestChallenge(intent);
    gateway.now = gateway.now.add(const Duration(minutes: 5));
    await expectLater(
      repository.verifyChallenge(ticket, '123456'),
      throwsA(failure(IdentityError.expired)),
    );
  });

  test('does not persist credentials for a mismatched principal', () async {
    gateway.wrongPrincipal = true;
    await expectLater(
      signIn(),
      throwsA(failure(IdentityError.invalidResponse)),
    );
    expect(repository.identity, isNull);
    expect(vault.token, isNull);
  });

  test('concurrent operations perform one serialized renewal', () async {
    await signIn();
    gateway.now = gateway.now.add(const Duration(minutes: 5));
    gateway.onRefresh = () => expect(vault.token, isNull);
    gateway.refreshBarrier = Completer<void>();
    final first = repository.validate();
    final second = repository.listSessions();
    gateway.refreshBarrier!.complete();
    await first;
    await second;
    expect(gateway.refreshes, 1);
    expect(vault.token, List.filled(43, 'b').join());
  });

  test('ambiguous rotation is not retried on restore', () async {
    await signIn();
    gateway.now = gateway.now.add(const Duration(minutes: 5));
    gateway.failRefresh = true;
    await expectLater(
      repository.validate(),
      throwsA(failure(IdentityError.unavailable)),
    );
    expect(await repository.restore(), isNull);
    expect(repository.identity, isNull);
    expect(vault.token, isNull);
    expect(gateway.refreshes, 1);
  });

  test('storage failure blocks renewal before any network call', () async {
    await signIn();
    gateway.now = gateway.now.add(const Duration(minutes: 5));
    vault.failClear = true;
    await expectLater(
      repository.validate(),
      throwsA(failure(IdentityError.storage)),
    );
    expect(gateway.refreshes, 0);
    expect(repository.identity, isNull);
  });

  test('restore consumes the persisted token and validates rotation', () async {
    vault.token = List.filled(43, 'a').join();
    gateway.onRefresh = () => expect(vault.token, isNull);
    expect((await repository.restore())?.accountId, 'account');
    expect(vault.token, List.filled(43, 'b').join());
  });

  test('server denial clears local identity and refresh material', () async {
    await signIn();
    gateway.denyCurrent = true;
    await expectLater(
      repository.validate(),
      throwsA(failure(IdentityError.denied)),
    );
    expect(repository.identity, isNull);
    expect(vault.token, isNull);
  });

  test('other-device revoke cannot target the current session', () async {
    await signIn();
    await expectLater(
      repository.revokeOther(RevocationMode.session, 'session'),
      throwsA(failure(IdentityError.invalidInput)),
    );
    await repository.revokeOther(RevocationMode.device, 'other');
    expect(gateway.revoked, RevocationMode.device);
    expect(repository.identity, isNotNull);
  });

  test('logout-all revokes remotely and clears local state', () async {
    await signIn();
    expect(await repository.logout(all: true), isTrue);
    expect(gateway.revoked, RevocationMode.all);
    expect(repository.identity, isNull);
    expect(vault.token, isNull);
  });

  test('offline logout reports unconfirmed remote revocation', () async {
    await signIn();
    gateway.failRevoke = true;
    expect(await repository.logout(), isFalse);
    expect(repository.identity, isNull);
    expect(vault.token, isNull);
  });
}
