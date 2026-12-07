import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:gr8_api_client/gr8_api_client.dart' as sdk;

void require(bool condition, String label) {
  if (!condition) throw StateError(label);
}

Future<void> main() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  const challenge = '00000000-0000-4000-8000-000000000001';
  const account = '00000000-0000-4000-8000-000000000002';
  const session = '00000000-0000-4000-8000-000000000003';
  const device = '00000000-0000-4000-8000-000000000004';
  const expires = '2030-01-01T00:00:00Z';
  const requestId = '0123456789abcdef0123456789abcdef';
  final refresh = List.filled(43, 'r').join();
  final rotated = List.filled(43, 's').join();
  final seen = <String>[];
  Map<String, Object> credentials(String token, String next) => {
    'account_id': account,
    'session_id': session,
    'device_id': device,
    'access_token': token,
    'refresh_token': next,
    'access_expires_at': expires,
    'expires_at': expires,
  };

  server.listen((request) async {
    final response = request.response;
    response.headers.contentType = ContentType.json;
    response.headers.set('X-Request-ID', requestId);
    response.headers.set('Cache-Control', 'no-store');
    final route = '${request.method} ${request.uri.path}';
    seen.add(route);
    try {
      require(request.headers.value('X-GR8-Transport') == 'native', 'transport');
      require(request.headers.value('Cookie') == null, 'unexpected cookie');
      require(request.headers.value('Origin') == null, 'unexpected origin');
      final bearer = request.headers.value('Authorization');
      final body = request.method == 'POST'
          ? jsonDecode(await utf8.decoder.bind(request).join()) as Map<String, Object?>
          : <String, Object?>{};
      switch (route) {
        case 'POST /api/v1/auth/challenges':
          require(bearer == null, 'challenge authorization');
          require(body['channel'] == 'email' && body['purpose'] == 'login', 'challenge payload');
          response.statusCode = 202;
          response.write(jsonEncode({'id': challenge, 'expires_at': expires}));
          break;
        case 'POST /api/v1/auth/sessions':
          require(bearer == null, 'session authorization');
          require(body['challenge_id'] == challenge && body['code'] == '123456', 'verification payload');
          response.write(jsonEncode(credentials('sample-access', refresh)));
          break;
        case 'GET /api/v1/auth/session':
          if (bearer == 'Bearer sample-access') {
            response.write(jsonEncode({
              'account_id': account,
              'session_id': session,
              'device_id': device,
              'created_at': expires,
              'expires_at': expires,
              'mfa_assured': false,
            }));
          } else {
            response.statusCode = 401;
            response.write(jsonEncode({
              'code': 'AUTH_DENIED',
              'message': 'Denied',
              'request_id': requestId,
            }));
          }
          break;
        case 'GET /api/v1/me/sessions':
          require(bearer == 'Bearer sample-access', 'list authorization');
          response.write(jsonEncode({
            'sessions': [
              {
                'session_id': session,
                'device_id': device,
                'label': 'Test device',
                'created_at': expires,
                'expires_at': expires,
                'current': true,
              },
            ],
            'truncated': false,
          }));
          break;
        case 'POST /api/v1/auth/refresh':
          require(bearer == null && body['refresh_token'] == refresh, 'refresh payload');
          response.write(jsonEncode(credentials('next-access', rotated)));
          break;
        case 'POST /api/v1/auth/revoke':
          require(bearer == 'Bearer next-access' && body['mode'] == 'current', 'revoke payload');
          response.statusCode = 204;
          break;
        default:
          response.statusCode = 404;
          break;
      }
    } catch (_) {
      response.statusCode = 500;
    } finally {
      await response.close();
    }
  });

  final client = sdk.Gr8ApiClient(
    basePathOverride: 'http://127.0.0.1:${server.port}/api',
  );
  final api = client.getIdentityApi();
  try {
    final requested = await api.requestChallenge(
      xGR8Transport: 'native',
      challengeRequest: sdk.ChallengeRequest((b) => b
        ..channel = sdk.ChallengeRequestChannelEnum.email
        ..address = 'learner@example.invalid'
        ..purpose = sdk.ChallengeRequestPurposeEnum.login),
    );
    require(requested.statusCode == 202 && requested.data?.id == challenge, 'challenge response');
    final verified = await api.verifyChallenge(
      xGR8Transport: 'native',
      verifyChallengeRequest: sdk.VerifyChallengeRequest((b) => b
        ..channel = sdk.VerifyChallengeRequestChannelEnum.email
        ..address = 'learner@example.invalid'
        ..purpose = sdk.VerifyChallengeRequestPurposeEnum.login
        ..challengeId = challenge
        ..code = '123456'),
    );
    require(verified.data?.refreshToken == refresh, 'credentials response');
    try {
      await api.getCurrentSession(xGR8Transport: 'native');
      throw StateError('Expected authorization denial');
    } on DioException catch (error) {
      require(error.response?.statusCode == 401, 'authorization denial');
    }
    client.setBearerAuth('NativeBearer', 'sample-access');
    final current = await api.getCurrentSession(xGR8Transport: 'native');
    require(current.data?.sessionId == session, 'principal response');
    final listed = await api.listSessions(xGR8Transport: 'native');
    require(listed.data?.sessions.first.deviceId == device, 'list response');
    client.removeBearerAuth('NativeBearer');
    final renewed = await api.refreshSession(
      xGR8Transport: 'native',
      refreshRequest: sdk.RefreshRequest((b) => b.refreshToken = refresh),
    );
    require(renewed.data?.refreshToken == rotated, 'rotation response');
    client.setBearerAuth('NativeBearer', 'next-access');
    final revoked = await api.revokeSession(
      xGR8Transport: 'native',
      revokeRequest: sdk.RevokeRequest((b) => b.mode = sdk.RevokeRequestModeEnum.current),
    );
    require(revoked.statusCode == 204, 'revoke response');
    require(seen.length == 7, 'request count');
    stdout.writeln('Native contract probe passed: six operations and authorization denial.');
  } finally {
    client.dio.close(force: true);
    await server.close(force: true);
  }
}
