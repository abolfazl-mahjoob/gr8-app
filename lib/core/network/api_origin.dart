/// Explicit, HTTPS-only origin for a future generated API client.
///
/// No default deployment address or credentials are bundled with the app.
final class ApiOrigin {
  ApiOrigin._(this.uri);

  static final _originPattern = RegExp(r'^https://[^/?#@\s\\]+/?$');

  factory ApiOrigin.parse(String value) {
    // Validate the original spelling before Uri normalizes empty user info
    // and dot segments. Those inputs must not become accepted origins.
    final match = _originPattern.firstMatch(value);
    if (match == null || match.end != value.length) {
      throw const FormatException('Expected an HTTPS API origin');
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      throw const FormatException('Expected an HTTPS API origin');
    }
    return ApiOrigin._(uri.replace(path: '/'));
  }

  final Uri uri;

  /// Base URI for the versioned client contract, without an environment default.
  Uri get apiBaseUri => uri.resolve('/api');
}
