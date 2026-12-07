import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/core/network/api_origin.dart';

void main() {
  test('normalizes an explicit HTTPS origin', () {
    final origin = ApiOrigin.parse('https://api.example.invalid');
    expect(origin.uri.toString(), 'https://api.example.invalid/');
    expect(origin.apiBaseUri.toString(), 'https://api.example.invalid/api');
    final withPort = ApiOrigin.parse('https://api.example.invalid:8443/');
    expect(withPort.uri.port, 8443);
  });

  for (final value in [
    '',
    '/api',
    'http://example.invalid',
    'https://user:pass@example.invalid',
    'https://@example.invalid',
    'https://example.invalid/private',
    'https://example.invalid/private/..',
    'https://example.invalid?',
    'https://example.invalid#',
    'https://example.invalid?token=value',
    'https://example.invalid#fragment',
    'https://example.invalid\n',
    r'https://example.invalid\private',
  ]) {
    test('rejects invalid origin: $value', () {
      expect(() => ApiOrigin.parse(value), throwsFormatException);
    });
  }
}
