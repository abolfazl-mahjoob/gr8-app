import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/core/network/api_origin.dart';
import 'package:gr8_app/features/auth/data/sdk_identity_gateway.dart';
import 'package:gr8_app/features/auth/domain/identity.dart';

const _challenge = '00000000-0000-4000-8000-000000000001';
const _account = '00000000-0000-4000-8000-000000000002';
const _session = '00000000-0000-4000-8000-000000000003';
const _device = '00000000-0000-4000-8000-000000000004';
const _expires = '2030-01-01T00:00:00Z';

final class FixtureTransport implements HttpClientAdapter {
  final calls = <RequestOptions>[];
  int? responseOverride;

  ResponseBody _response(int status, Object? body) => ResponseBody.fromString(
    body == null ? '' : jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  Map<String, Object> _credentials(String token) => {
    'account_id': _account,
    'session_id': _session,
    'device_id': _device,
    'access_token': token,
    'refresh_token': List.filled(43, 'r').join(),
    'access_expires_at': _expires,
    'expires_at': _expires,
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(options);
    if (responseOverride case final status?) {
      return _response(status, null);
    }
    return switch (options.uri.path) {
      '/api/v1/auth/challenges' => _response(202, {
        'id': _challenge,
        'expires_at': _expires,
      }),
      '/api/v1/auth/sessions' => _response(200, _credentials('access')),
      '/api/v1/auth/refresh' => _response(200, _credentials('renewed')),
      '/api/v1/auth/session' => _response(200, {
        'account_id': _account,
        'session_id': _session,
        'device_id': _device,
        'created_at': _expires,
        'expires_at': _expires,
        'mfa_assured': false,
      }),
      '/api/v1/me/sessions' => _response(200, {
        'sessions': [
          {
            'session_id': _session,
            'device_id': _device,
            'label': 'Test device',
            'created_at': _expires,
            'expires_at': _expires,
            'current': true,
          },
        ],
        'truncated': false,
      }),
      '/api/v1/auth/revoke' => _response(204, null),
      _ => _response(404, null),
    };
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late FixtureTransport transport;
  late SdkIdentityGateway gateway;
  late AuthIntent intent;

  setUp(() {
    transport = FixtureTransport();
    gateway = SdkIdentityGateway(
      ApiOrigin.parse('https://api.example.invalid'),
      adapter: transport,
    );
    intent = AuthIntent(
      channel: ContactChannel.email,
      address: 'learner@example.invalid',
      purpose: AuthPurpose.login,
    );
  });

  tearDown(() => gateway.close());

  test('all six operations use the generated SDK and scoped headers', () async {
    final challenge = await gateway.requestChallenge(intent);
    expect(challenge.id, _challenge);
    final credentials = await gateway.verifyChallenge(challenge, '123456');
    expect(credentials.identity.sessionId, _session);
    expect((await gateway.current('access')).accountId, _account);
    expect(
      (await gateway.listSessions('access')).sessions.single.current,
      true,
    );
    expect(
      (await gateway.refresh(credentials.refreshToken)).accessToken,
      'renewed',
    );
    await gateway.revoke('renewed', RevocationMode.current);

    expect(transport.calls, hasLength(6));
    for (final request in transport.calls) {
      expect(request.uri.scheme, 'https');
      expect(request.uri.host, 'api.example.invalid');
      expect(request.headers['X-GR8-Transport'], 'native');
      expect(request.headers['Cookie'], isNull);
      expect(request.headers['Origin'], isNull);
      expect(request.followRedirects, isFalse);
    }
    final auth = transport.calls
        .map((request) => request.headers['Authorization'])
        .toList();
    expect(auth, [
      null,
      null,
      'Bearer access',
      'Bearer access',
      null,
      'Bearer renewed',
    ]);
  });

  test('denial and rate limit are sanitized without retry', () async {
    transport.responseOverride = 401;
    await expectLater(
      gateway.current('access'),
      throwsA(
        isA<IdentityFailure>().having(
          (failure) => failure.kind,
          'kind',
          IdentityError.denied,
        ),
      ),
    );
    transport.responseOverride = 429;
    await expectLater(
      gateway.requestChallenge(intent),
      throwsA(
        isA<IdentityFailure>().having(
          (failure) => failure.kind,
          'kind',
          IdentityError.rateLimited,
        ),
      ),
    );
    expect(transport.calls, hasLength(2));
  });

  test('unexpected redirect is rejected without following it', () async {
    transport.responseOverride = 302;
    await expectLater(
      gateway.current('access'),
      throwsA(
        isA<IdentityFailure>().having(
          (failure) => failure.kind,
          'kind',
          IdentityError.invalidResponse,
        ),
      ),
    );
    expect(transport.calls, hasLength(1));
  });
}
