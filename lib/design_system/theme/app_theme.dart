import 'package:flutter/material.dart';

import '../tokens/brand_colors.dart';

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
    outlineVariant: dark ? BrandColors.darkLine : BrandColors.line,
    error: dark ? BrandColors.darkDanger : BrandColors.danger,
    onError: dark ? BrandColors.ink : BrandColors.surface,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? BrandColors.ink : BrandColors.background,
  );
}
