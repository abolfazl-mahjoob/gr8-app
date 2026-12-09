/// Owner-supplied artwork ships in all builds. Private typefaces remain
/// opt-in through the approved disposable build staging process.
abstract final class BrandAssets {
  static const enabled = bool.fromEnvironment('GR8_BRAND_ASSETS');
  static const bodyFamily = 'Dana';
  static const numberFamily = 'Nunito';
  // The original Nunito subset omits spaces and digits. Use Latin system
  // glyphs for those characters, not the Persian-number face.
  static const latinFallback = ['Roboto', 'Arial', 'sans-serif'];
  static const displayFamily = 'Pinar';
  static const lightLogo = 'assets/brand-source/logo.png';
  static const darkLogo = lightLogo;
  static const icon = 'assets/brand-source/app-icon.png';
}
