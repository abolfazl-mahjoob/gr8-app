/// Approved native assets are embedded only by an authorized local build.
/// The public development checkout deliberately contains no private artwork
/// or typeface binaries. No runtime network request is used.
abstract final class BrandAssets {
  static const enabled = bool.fromEnvironment('GR8_BRAND_ASSETS');
  static const bodyFamily = 'Dana';
  static const numberFamily = 'Nunito';
  // The original Nunito subset omits spaces and digits. Use Latin system
  // glyphs for those characters, not the Persian-number face.
  static const latinFallback = ['Roboto', 'Arial', 'sans-serif'];
  static const displayFamily = 'Pinar';
  static const lightLogo = 'assets/brand/logo-blue.png';
  static const darkLogo = 'assets/brand/logo-white.png';
  static const icon = 'assets/brand/icon-blue.png';
}
