import 'package:dio/dio.dart';
import 'package:gr8_api_client/gr8_api_client.dart' as sdk;

import '../../../core/network/api_origin.dart';
import '../domain/identity.dart';

/// Uses only the reviewed, generated native contract. The SDK's mutable
/// bearer-auth interceptor is not used: authorization is per request.
/// No redirects, cookies, retry interceptor or request/response logging.
final class SdkIdentityGateway implements IdentityGateway {
  SdkIdentityGateway(
    ApiOrigin origin, {
    HttpClientAdapter? adapter,
    String deviceLabel = 'GR8',
  }) : _deviceLabel = deviceLabel,
       _dio = Dio(
         BaseOptions(
           baseUrl: origin.apiBaseUri.toString(),
           connectTimeout: const Duration(seconds: 10),
           sendTimeout: const Duration(seconds: 10),
           receiveTimeout: const Duration(seconds: 15),
           followRedirects: false,
           maxRedirects: 0,
         ),
       ) {
    if (adapter != null) _dio.httpClientAdapter = adapter;
    _api = sdk.Gr8ApiClient(
      dio: _dio,
      interceptors: const <Interceptor>[],
    ).getIdentityApi();
  }

  final Dio _dio;
  final String _deviceLabel;
  late final sdk.IdentityApi _api;

  void close() => _dio.close(force: true);

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on IdentityFailure {
      rethrow;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      final kind = switch (status) {
        400 || 413 || 415 => IdentityError.invalidInput,
        401 || 403 => IdentityError.denied,
        429 => IdentityError.rateLimited,
        500 || 502 || 503 || 504 || null => IdentityError.unavailable,
        _ => IdentityError.invalidResponse,
      };
      throw IdentityFailure(kind);
    } catch (_) {
      // Generated model and serializer failures must not disclose raw payloads.
      throw const IdentityFailure(IdentityError.invalidResponse);
    }
  }

  T _data<T>(Response<T> response, int status) {
    final data = response.data;
    if (response.statusCode != status || data == null) {
      throw const IdentityFailure(IdentityError.invalidResponse);
    }
    return data;
  }

  Map<String, String> _bearer(String token) => {
    'Authorization': 'Bearer $token',
  };

  SessionIdentity _identity(
    String accountId,
    String sessionId,
    String deviceId,
    DateTime expiresAt,
  ) => SessionIdentity(
    accountId: accountId,
    sessionId: sessionId,
    deviceId: deviceId,
    expiresAt: expiresAt,
  );

  SessionCredentials _credentials(sdk.Credentials value) => SessionCredentials(
    identity: _identity(
      value.accountId,
      value.sessionId,
      value.deviceId,
      value.expiresAt,
    ),
    accessToken: value.accessToken,
    refreshToken: value.refreshToken,
    accessExpiresAt: value.accessExpiresAt,
  );

  @override
  Future<ChallengeTicket> requestChallenge(AuthIntent intent) =>
      _call(() async {
        final result = _data(
          await _api.requestChallenge(
            xGR8Transport: 'native',
            challengeRequest: sdk.ChallengeRequest(
              (b) => b
                ..channel = sdk.ChallengeRequestChannelEnum.valueOf(
                  intent.channel.name,
                )
                ..address = intent.address
                ..purpose = sdk.ChallengeRequestPurposeEnum.valueOf(
                  intent.purpose.name,
                ),
            ),
          ),
          202,
        );
        return ChallengeTicket(
          id: result.id,
          intent: intent,
          expiresAt: result.expiresAt,
        );
      });

  @override
  Future<SessionCredentials> verifyChallenge(
    ChallengeTicket ticket,
    String code,
  ) => _call(() async {
    final intent = ticket.intent;
    return _credentials(
      _data(
        await _api.verifyChallenge(
          xGR8Transport: 'native',
          verifyChallengeRequest: sdk.VerifyChallengeRequest(
            (b) => b
              ..channel = sdk.VerifyChallengeRequestChannelEnum.valueOf(
                intent.channel.name,
              )
              ..address = intent.address
              ..purpose = sdk.VerifyChallengeRequestPurposeEnum.valueOf(
                intent.purpose.name,
              )
              ..challengeId = ticket.id
              ..code = code
              ..deviceLabel = _deviceLabel,
          ),
        ),
        200,
      ),
    );
  });

  @override
  Future<SessionCredentials> refresh(String refreshToken) => _call(
    () async => _credentials(
      _data(
        await _api.refreshSession(
          xGR8Transport: 'native',
          refreshRequest: sdk.RefreshRequest(
            (b) => b.refreshToken = refreshToken,
          ),
        ),
        200,
      ),
    ),
  );

  @override
  Future<SessionIdentity> current(String accessToken) => _call(() async {
    final value = _data(
      await _api.getCurrentSession(
        xGR8Transport: 'native',
        headers: _bearer(accessToken),
      ),
      200,
    );
    return _identity(
      value.accountId,
      value.sessionId,
      value.deviceId,
      value.expiresAt,
    );
  });

  @override
  Future<DeviceSessions> listSessions(String accessToken) => _call(() async {
    final value = _data(
      await _api.listSessions(
        xGR8Transport: 'native',
        headers: _bearer(accessToken),
      ),
      200,
    );
    return DeviceSessions(
      sessions: value.sessions.map(
        (session) => DeviceSession(
          sessionId: session.sessionId,
          deviceId: session.deviceId,
          label: session.label,
          createdAt: session.createdAt,
          expiresAt: session.expiresAt,
          current: session.current,
        ),
      ),
      truncated: value.truncated,
    );
  });

  @override
  Future<void> revoke(
    String accessToken,
    RevocationMode mode, {
    String? target,
  }) => _call(() async {
    final response = await _api.revokeSession(
      xGR8Transport: 'native',
      headers: _bearer(accessToken),
      revokeRequest: sdk.RevokeRequest(
        (b) => b
          ..mode = sdk.RevokeRequestModeEnum.valueOf(mode.name)
          ..target = target,
      ),
    );
    if (response.statusCode != 204) {
      throw const IdentityFailure(IdentityError.invalidResponse);
    }
  });
}
