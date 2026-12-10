/// Owner-supplied artwork ships in all builds. Private typefaces remain
/// opt-in through the approved disposable build staging process.
abstract final class BrandAssets {
  static const enabled = bool.fromEnvironment('GR8_BRAND_ASSETS');
  static const bodyFamily = 'Dana';
  static const numberFamily = 'Nunito';
  // Latin-only Nunito intentionally falls back to Dana for Persian glyphs
  // and numerals. Keep all other fallback order in this single token.
  static const systemFallback = ['Roboto', 'Arial', 'sans-serif'];
  static const latinFallback = [bodyFamily, ...systemFallback];
  static const bodyFallback = [numberFamily, ...systemFallback];
  static const displayFamily = 'Pinar';
  static const lightLogo = 'assets/brand-source/logo.png';
  static const darkLogo = lightLogo;
  static const icon = 'assets/brand-source/app-icon.png';
}
