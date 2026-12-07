/// Application-facing identity types, not a second wire contract.
/// The native OpenAPI SDK adapter owns all request/response serialization.
/// Normalize Persian and Arabic-Indic digits without changing other input.
/// Phone addresses still require an explicit international country code.
String normalizeIdentityDigits(String value) => String.fromCharCodes(
  value.codeUnits.map((unit) {
    if (unit >= 0x06f0 && unit <= 0x06f9) return unit - 0x06f0 + 0x30;
    if (unit >= 0x0660 && unit <= 0x0669) return unit - 0x0660 + 0x30;
    return unit;
  }),
);

enum ContactChannel { sms, email }

enum AuthPurpose { register, login, recover }

enum RevocationMode { current, all, session, device }

enum IdentityError {
  denied,
  invalidInput,
  rateLimited,
  unavailable,
  invalidResponse,
  storage,
  expired,
}

final class IdentityFailure implements Exception {
  const IdentityFailure(this.kind);

  final IdentityError kind;

  // Do not include an address, token, OTP, request body or provider response.
  @override
  String toString() => 'IdentityFailure(${kind.name})';
}

final class AuthIntent {
  AuthIntent({
    required this.channel,
    required String address,
    required this.purpose,
  }) : address = channel == ContactChannel.sms
           ? normalizeIdentityDigits(
               address.trim(),
             ).replaceAll(RegExp(r'[\s()-]'), '')
           : address.trim() {
    final valid = switch (channel) {
      ContactChannel.sms => RegExp(
        r'^\+[1-9][0-9]{6,14}$',
      ).hasMatch(this.address),
      ContactChannel.email =>
        this.address.length <= 254 &&
            RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(this.address),
    };
    if (!valid) {
      throw const IdentityFailure(IdentityError.invalidInput);
    }
  }

  final ContactChannel channel;
  final String address;
  final AuthPurpose purpose;
}

final class ChallengeTicket {
  const ChallengeTicket({
    required this.id,
    required this.intent,
    required this.expiresAt,
  });

  final String id;
  final AuthIntent intent;
  final DateTime expiresAt;
}

final class SessionIdentity {
  const SessionIdentity({
    required this.accountId,
    required this.sessionId,
    required this.deviceId,
    required this.expiresAt,
  });

  final String accountId;
  final String sessionId;
  final String deviceId;
  final DateTime expiresAt;

  bool sameSession(SessionIdentity other) =>
      accountId == other.accountId &&
      sessionId == other.sessionId &&
      deviceId == other.deviceId;
}

final class SessionCredentials {
  const SessionCredentials({
    required this.identity,
    required this.accessToken,
    required this.refreshToken,
    required this.accessExpiresAt,
  });

  final SessionIdentity identity;
  final String accessToken;
  final String refreshToken;
  final DateTime accessExpiresAt;
}

final class DeviceSession {
  const DeviceSession({
    required this.sessionId,
    required this.deviceId,
    required this.label,
    required this.createdAt,
    required this.expiresAt,
    required this.current,
  });

  final String sessionId;
  final String deviceId;
  final String label;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool current;
}

final class DeviceSessions {
  DeviceSessions({
    required Iterable<DeviceSession> sessions,
    required this.truncated,
  }) : sessions = List.unmodifiable(sessions);

  final List<DeviceSession> sessions;
  final bool truncated;
}

abstract interface class IdentityGateway {
  Future<ChallengeTicket> requestChallenge(AuthIntent intent);

  Future<SessionCredentials> verifyChallenge(
    ChallengeTicket ticket,
    String code,
  );

  Future<SessionCredentials> refresh(String refreshToken);

  Future<SessionIdentity> current(String accessToken);

  Future<DeviceSessions> listSessions(String accessToken);

  Future<void> revoke(
    String accessToken,
    RevocationMode mode, {
    String? target,
  });
}

/// Dedicated, origin-bound native secret storage. Never a plain-text fallback.
/// Only the refresh token is persisted; access credentials stay in memory.
abstract interface class RefreshVault {
  Future<String?> read();

  Future<void> write(String refreshToken);

  Future<void> clear();
}
