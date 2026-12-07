/// Explicit, HTTPS-only origin for a future generated API client.
///
/// No default deployment address or credentials are bundled with the app.
final class ApiOrigin {
  ApiOrigin._(this.uri);

  factory ApiOrigin.parse(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.authority.contains('@') ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      throw const FormatException('Expected an HTTPS API origin');
    }
    return ApiOrigin._(uri.replace(path: '/'));
  }

  final Uri uri;
}
