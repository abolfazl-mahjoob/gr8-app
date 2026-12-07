import '../domain/identity.dart';

/// Owns the sole active native session and serializes all identity operations.
/// A refresh token is one-use: remove it from durable storage before sending
/// it, and never retry it after an ambiguous response or process interruption.
final class IdentityRepository {
  IdentityRepository({
    required IdentityGateway gateway,
    required RefreshVault vault,
    DateTime Function()? now,
  }) : _gateway = gateway,
       _vault = vault,
       _now = now ?? DateTime.now;

  final IdentityGateway _gateway;
  final RefreshVault _vault;
  final DateTime Function() _now;
  Future<void> _tail = Future<void>.value();
  SessionCredentials? _active;
  ChallengeTicket? _pending;
  bool _mustClear = false;

  SessionIdentity? get identity => _active?.identity;

  Future<T> _serial<T>(Future<T> Function() task) {
    final result = _tail.then((_) => task());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<T> _storage<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (_) {
      _active = null;
      throw const IdentityFailure(IdentityError.storage);
    }
  }

  Future<void> _clearVault() async {
    _mustClear = true;
    await _storage(_vault.clear);
    _mustClear = false;
  }

  Future<void> _clear() async {
    _active = null;
    _pending = null;
    await _clearVault();
  }

  Future<ChallengeTicket> requestChallenge(AuthIntent intent) =>
      _serial(() async {
        if (_active != null) {
          throw const IdentityFailure(IdentityError.denied);
        }
        final previous = _pending;
        _pending = null;
        final ChallengeTicket ticket;
        try {
          ticket = await _gateway.requestChallenge(intent);
        } on IdentityFailure catch (failure) {
          // A definitive rate limit cannot consume a new challenge. Retain
          // only the matching still-valid ticket; ambiguous failures do not.
          if (failure.kind == IdentityError.rateLimited &&
              previous != null &&
              identical(previous.intent, intent) &&
              previous.expiresAt.isAfter(_now())) {
            _pending = previous;
          }
          rethrow;
        }
        if (ticket.id.isEmpty ||
            !ticket.expiresAt.isAfter(_now()) ||
            !identical(ticket.intent, intent)) {
          throw const IdentityFailure(IdentityError.invalidResponse);
        }
        _pending = ticket;
        return ticket;
      });

  Future<void> cancelChallenge() => _serial(() async {
    _pending = null;
  });

  Future<SessionIdentity> verifyChallenge(
    ChallengeTicket ticket,
    String code,
  ) => _serial(() async {
    if (!identical(ticket, _pending) || _active != null) {
      throw const IdentityFailure(IdentityError.denied);
    }
    if (!ticket.expiresAt.isAfter(_now())) {
      _pending = null;
      throw const IdentityFailure(IdentityError.expired);
    }
    if (!RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      throw const IdentityFailure(IdentityError.invalidInput);
    }
    // A previous unconfirmed local logout must not revive another session.
    await _clearVault();
    final credentials = await _gateway.verifyChallenge(ticket, code);
    _pending = null;
    return _accept(credentials);
  });

  /// A restored refresh token is consumed at most once, even after a crash.
  Future<SessionIdentity?> restore() => _serial(() async {
    if (_active != null) {
      return (await _requireCredentials()).identity;
    }
    if (_mustClear) {
      throw const IdentityFailure(IdentityError.storage);
    }
    final token = await _storage(_vault.read);
    if (token == null) return null;
    await _clearVault();
    if (!_validRefresh(token)) {
      throw const IdentityFailure(IdentityError.invalidResponse);
    }
    return _accept(await _gateway.refresh(token), previousRefresh: token);
  });

  bool _validRefresh(String value) =>
      RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(value);

  Future<SessionIdentity> _accept(
    SessionCredentials credentials, {
    SessionIdentity? previous,
    String? previousRefresh,
  }) async {
    final now = _now();
    if (credentials.accessToken.isEmpty ||
        credentials.accessToken.length > 1024 ||
        !_validRefresh(credentials.refreshToken) ||
        credentials.refreshToken == previousRefresh ||
        !credentials.accessExpiresAt.isAfter(now) ||
        !credentials.identity.expiresAt.isAfter(now) ||
        credentials.accessExpiresAt.isAfter(credentials.identity.expiresAt) ||
        (previous != null && !previous.sameSession(credentials.identity))) {
      throw const IdentityFailure(IdentityError.invalidResponse);
    }
    final confirmed = await _gateway.current(credentials.accessToken);
    if (!confirmed.sameSession(credentials.identity) ||
        !confirmed.expiresAt.isAfter(_now()) ||
        !confirmed.expiresAt.isAtSameMomentAs(credentials.identity.expiresAt)) {
      throw const IdentityFailure(IdentityError.invalidResponse);
    }
    try {
      await _storage(() => _vault.write(credentials.refreshToken));
    } on IdentityFailure {
      await _clearVault();
      rethrow;
    }
    _active = credentials;
    return confirmed;
  }

  Future<SessionCredentials> _requireCredentials() async {
    final credentials = _active;
    if (credentials == null) {
      throw const IdentityFailure(IdentityError.denied);
    }
    if (!credentials.identity.expiresAt.isAfter(_now())) {
      await _clear();
      throw const IdentityFailure(IdentityError.expired);
    }
    if (credentials.accessExpiresAt.isAfter(
      _now().add(const Duration(seconds: 15)),
    )) {
      return credentials;
    }
    _active = null;
    await _clearVault();
    final next = await _gateway.refresh(credentials.refreshToken);
    await _accept(
      next,
      previous: credentials.identity,
      previousRefresh: credentials.refreshToken,
    );
    return _active!;
  }

  /// Check server authority on foreground/resume and before sensitive UI.
  Future<SessionIdentity> validate() => _serial(() async {
    final credentials = await _requireCredentials();
    try {
      final current = await _gateway.current(credentials.accessToken);
      if (!current.sameSession(credentials.identity) ||
          !current.expiresAt.isAfter(_now())) {
        await _clear();
        throw const IdentityFailure(IdentityError.invalidResponse);
      }
      return current;
    } on IdentityFailure catch (failure) {
      if (failure.kind == IdentityError.denied ||
          failure.kind == IdentityError.invalidResponse) {
        await _clear();
      }
      rethrow;
    }
  });

  Future<DeviceSessions> listSessions() => _serial(() async {
    final credentials = await _requireCredentials();
    try {
      return await _gateway.listSessions(credentials.accessToken);
    } on IdentityFailure catch (failure) {
      if (failure.kind == IdentityError.denied) await _clear();
      rethrow;
    }
  });

  Future<void> revokeOther(RevocationMode mode, String target) =>
      _serial(() async {
        final credentials = await _requireCredentials();
        final own = credentials.identity;
        if (target.isEmpty ||
            (mode != RevocationMode.session && mode != RevocationMode.device) ||
            (mode == RevocationMode.session && target == own.sessionId) ||
            (mode == RevocationMode.device && target == own.deviceId)) {
          throw const IdentityFailure(IdentityError.invalidInput);
        }
        try {
          await _gateway.revoke(credentials.accessToken, mode, target: target);
        } on IdentityFailure catch (failure) {
          if (failure.kind == IdentityError.denied) await _clear();
          rethrow;
        }
      });

  /// Local sign-out must succeed even if the network is down. Return false
  /// when remote revocation was not confirmed; do not report it as successful.
  /// A vault failure is an explicit blocking error, not a successful logout.
  Future<bool> logout({bool all = false}) => _serial(() async {
    SessionCredentials? credentials;
    try {
      credentials = await _requireCredentials();
    } on IdentityFailure {
      // Clear any retained refresh material even if renewal failed.
    }
    try {
      await _clear();
    } on IdentityFailure {
      if (credentials != null) {
        try {
          await _gateway.revoke(
            credentials.accessToken,
            all ? RevocationMode.all : RevocationMode.current,
          );
        } on IdentityFailure {
          // Storage failure remains the primary failure.
        }
      }
      rethrow;
    }
    if (credentials == null) return false;
    try {
      await _gateway.revoke(
        credentials.accessToken,
        all ? RevocationMode.all : RevocationMode.current,
      );
      return true;
    } on IdentityFailure {
      return false;
    }
  });
}
