import 'dart:async';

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
  int currentChecks = 0;
  Completer<void>? currentBarrier;
  bool failRevoke = false;
  bool wrongPrincipal = false;
  RevocationMode? revoked;
  String? revokedTarget;
  AuthIntent? requestedIntent;
  IdentityError? challengeFailure;
  String? submittedCode;
  DeviceSessions? listedSessions;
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
  Future<ChallengeTicket> requestChallenge(AuthIntent intent) async {
    requestedIntent = intent;
    if (challengeFailure case final failure?) {
      throw IdentityFailure(failure);
    }
    return ChallengeTicket(
      id: 'challenge',
      intent: intent,
      expiresAt: now.add(const Duration(minutes: 5)),
    );
  }

  @override
  Future<SessionCredentials> verifyChallenge(
    ChallengeTicket ticket,
    String code,
  ) async {
    submittedCode = code;
    return credentials('a');
  }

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
    currentChecks++;
    await currentBarrier?.future;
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
      listedSessions ?? DeviceSessions(sessions: const [], truncated: false);

  @override
  Future<void> revoke(
    String accessToken,
    RevocationMode mode, {
    String? target,
  }) async {
    if (failRevoke) throw const IdentityFailure(IdentityError.unavailable);
    revoked = mode;
    revokedTarget = target;
  }
}
