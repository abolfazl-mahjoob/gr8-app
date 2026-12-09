import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/design_system/theme/app_theme.dart';
import 'package:gr8_app/design_system/tokens/brand_assets.dart';
import 'package:gr8_app/design_system/tokens/brand_colors.dart';

double contrast(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  return a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
}

void expectContrast(Color foreground, Color background) {
  expect(contrast(foreground, background), greaterThanOrEqualTo(4.5));
}

void main() {
  test('light and dark themes use the brand palette', () {
    final light = buildAppTheme();
    final dark = buildAppTheme(Brightness.dark);
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(light.colorScheme.primary, BrandColors.primary);
    expect(dark.colorScheme.primary, BrandColors.darkAccent);
    expect(light.scaffoldBackgroundColor, BrandColors.background);
    expect(dark.scaffoldBackgroundColor, BrandColors.ink);
  });

  test('brand typography reaches all Material text slots', () {
    final theme = applyBrandTypography(buildAppTheme());
    for (final textTheme in [theme.textTheme, theme.primaryTextTheme]) {
      final styles = [
        textTheme.displayLarge,
        textTheme.displayMedium,
        textTheme.displaySmall,
        textTheme.headlineLarge,
        textTheme.headlineMedium,
        textTheme.headlineSmall,
        textTheme.titleLarge,
        textTheme.titleMedium,
        textTheme.titleSmall,
        textTheme.bodyLarge,
        textTheme.bodyMedium,
        textTheme.bodySmall,
        textTheme.labelLarge,
        textTheme.labelMedium,
        textTheme.labelSmall,
      ];
      for (final style in styles) {
        expect(style?.fontFamily, BrandAssets.bodyFamily);
        expect(style?.fontFamilyFallback, BrandAssets.bodyFallback);
      }
    }
  });

  for (final brightness in Brightness.values) {
    test('semantic text contrast in ${brightness.name}', () {
      final theme = buildAppTheme(brightness);
      final scheme = theme.colorScheme;
      expectContrast(scheme.onPrimary, scheme.primary);
      expectContrast(scheme.onSecondary, scheme.secondary);
      expectContrast(scheme.onSurface, scheme.surface);
      expectContrast(scheme.onSurfaceVariant, scheme.surface);
      expectContrast(scheme.onError, scheme.error);
      expectContrast(scheme.onSurface, theme.scaffoldBackgroundColor);
    });
  }
}
