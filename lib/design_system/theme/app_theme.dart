import 'package:flutter/material.dart';

import '../tokens/brand_colors.dart';
import '../tokens/brand_metrics.dart';

ThemeData buildAppTheme([Brightness brightness = Brightness.light]) {
  final dark = brightness == Brightness.dark;
  final base = ColorScheme.fromSeed(
    seedColor: BrandColors.primary,
    brightness: brightness,
  );
  final scheme = base.copyWith(
    primary: dark ? BrandColors.darkAccent : BrandColors.primary,
    onPrimary: dark ? BrandColors.ink : BrandColors.onPrimary,
    primaryContainer: dark ? BrandColors.darkSoft : BrandColors.soft,
    onPrimaryContainer: dark ? BrandColors.soft : BrandColors.ink,
    secondary: BrandColors.accent,
    onSecondary: BrandColors.ink,
    surface: dark ? BrandColors.darkSurface : BrandColors.surface,
    onSurface: dark ? BrandColors.soft : BrandColors.ink,
    onSurfaceVariant: dark ? BrandColors.darkMuted : BrandColors.muted,
    outline: dark ? BrandColors.darkControlLine : BrandColors.controlLine,
    outlineVariant: dark ? BrandColors.darkLine : BrandColors.line,
    error: dark ? BrandColors.darkDanger : BrandColors.danger,
    onError: dark ? BrandColors.ink : BrandColors.surface,
  );

  final corners = BorderRadius.circular(BrandMetrics.radiusMedium);
  final shape = RoundedRectangleBorder(borderRadius: corners);
  const controlSize = Size(0, BrandMetrics.touchTarget);
  const padding = EdgeInsets.symmetric(
    horizontal: BrandMetrics.spaceMedium,
    vertical: BrandMetrics.spaceSmall,
  );
  OutlineInputBorder fieldBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: corners,
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? BrandColors.ink : BrandColors.background,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    textTheme: const TextTheme(
      headlineSmall: TextStyle(fontSize: 22, height: 1.55),
      titleLarge: TextStyle(fontSize: 18, height: 1.55),
      titleMedium: TextStyle(fontSize: 18, height: 1.55),
      bodyMedium: TextStyle(fontSize: 14, height: 1.75),
      bodySmall: TextStyle(fontSize: 12, height: 1.75),
      labelLarge: TextStyle(fontSize: 13, height: 1.55),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        disabledBackgroundColor: dark
            ? BrandColors.darkDisabledBackground
            : BrandColors.disabledBackground,
        disabledForegroundColor: dark
            ? BrandColors.darkDisabledForeground
            : BrandColors.disabledForeground,
        minimumSize: controlSize,
        padding: padding,
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        minimumSize: controlSize,
        padding: padding,
        shape: shape,
        side: BorderSide(color: scheme.outline),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size.square(BrandMetrics.touchTarget),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: scheme.surface,
      contentPadding: padding,
      border: fieldBorder(scheme.outline),
      enabledBorder: fieldBorder(scheme.outline),
      focusedBorder: fieldBorder(scheme.primary, width: 2),
      errorBorder: fieldBorder(scheme.error),
      focusedErrorBorder: fieldBorder(scheme.error, width: 2),
      disabledBorder: fieldBorder(scheme.outlineVariant),
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BrandMetrics.radiusLarge),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
  );
}
