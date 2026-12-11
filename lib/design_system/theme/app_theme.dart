import 'package:flutter/material.dart';

import '../motion/gr8_motion.dart';
import '../tokens/brand_assets.dart';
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

  final theme = ThemeData(
    useMaterial3: true,
    pageTransitionsTheme: Gr8Motion.pageTransitions,
    fontFamily: BrandAssets.enabled ? BrandAssets.bodyFamily : null,
    fontFamilyFallback: BrandAssets.enabled ? BrandAssets.bodyFallback : null,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? BrandColors.ink : BrandColors.background,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    textTheme: const TextTheme(
      headlineSmall: TextStyle(fontSize: 24, height: 1.7),
      titleLarge: TextStyle(
        fontSize: 18,
        height: 1.55,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: TextStyle(fontSize: 18, height: 1.55),
      bodyMedium: TextStyle(fontSize: 14, height: 1.75),
      bodySmall: TextStyle(fontSize: 12, height: 1.75),
      labelLarge: TextStyle(
        fontSize: 13,
        height: 1.55,
        fontWeight: FontWeight.w700,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: BrandColors.primary,
        foregroundColor: BrandColors.onPrimary,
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
        foregroundColor: scheme.primary,
        backgroundColor: scheme.surface,
        minimumSize: controlSize,
        padding: padding,
        shape: shape,
        side: BorderSide(color: scheme.outline),
      ),
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surface,
      selectedColor: scheme.primaryContainer,
      side: BorderSide(color: scheme.outlineVariant),
      shape: const StadiumBorder(),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size.square(BrandMetrics.touchTarget),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return dark
              ? BrandColors.darkDisabledBackground
              : BrandColors.disabledBackground;
        }
        return scheme.surface;
      }),
      hoverColor: scheme.primary.withValues(alpha: .04),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.error)
              ? scheme.error
              : states.contains(WidgetState.focused)
              ? scheme.primary
              : scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
      hintStyle: TextStyle(color: scheme.onSurfaceVariant),
      constraints: const BoxConstraints(minHeight: BrandMetrics.touchTarget),
      border: fieldBorder(scheme.outline),
      enabledBorder: fieldBorder(scheme.outline),
      focusedBorder: fieldBorder(scheme.primary, width: 2),
      errorBorder: fieldBorder(scheme.error),
      focusedErrorBorder: fieldBorder(scheme.error, width: 2),
      disabledBorder: fieldBorder(scheme.outlineVariant),
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BrandMetrics.radiusLarge),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
  );
  return BrandAssets.enabled ? applyBrandTypography(theme) : theme;
}

/// Apply the same families to every Material text slot, including controls.
ThemeData applyBrandTypography(ThemeData theme) => theme.copyWith(
  textTheme: theme.textTheme.apply(
    fontFamily: BrandAssets.bodyFamily,
    fontFamilyFallback: BrandAssets.bodyFallback,
  ),
  primaryTextTheme: theme.primaryTextTheme.apply(
    fontFamily: BrandAssets.bodyFamily,
    fontFamilyFallback: BrandAssets.bodyFallback,
  ),
);
