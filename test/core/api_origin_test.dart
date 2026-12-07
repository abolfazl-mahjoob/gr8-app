import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/core/network/api_origin.dart';

void main() {
  test('normalizes an explicit HTTPS origin', () {
    final origin = ApiOrigin.parse('https://api.example.invalid');
    expect(origin.uri.toString(), 'https://api.example.invalid/');
  });

  test('rejects insecure or ambiguous origins', () {
    for (final value in [
      '',
      '/api',
      'http://example.invalid',
      'https://user:pass@example.invalid',
      'https://@example.invalid',
      'https://example.invalid/private',
      'https://example.invalid?token=value',
      'https://example.invalid#fragment',
    ]) {
      expect(() => ApiOrigin.parse(value), throwsFormatException);
    }
  });
}
