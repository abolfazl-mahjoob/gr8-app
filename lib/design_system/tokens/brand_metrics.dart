/// Shared native spacing, shape and type scale.
abstract final class BrandMetrics {
  static const spaceSmall = 8.0;
  static const spaceMedium = 16.0;
  static const spaceLarge = 24.0;
  static const radiusMedium = 12.0;
  static const radiusLarge = 16.0;

  static const compactWidth = 640.0;
  static const expandedWidth = 1024.0;
  static const contentMaxWidth = 1040.0;

  static double contentInset(double width) {
    if (width >= expandedWidth) return 32;
    if (width >= compactWidth) return 24;
    return width < 360 ? 12 : 16;
  }

  // Native controls retain a 48 logical-pixel minimum touch target.
  static const touchTarget = 48.0;
}
