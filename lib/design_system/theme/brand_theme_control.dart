import 'package:flutter/material.dart';

import '../components/gr8_icon.dart';

/// The app owns the theme preference; surfaces only request a change.
class BrandThemeControl extends InheritedWidget {
  const BrandThemeControl({
    required this.onToggle,
    this.mode = ThemeMode.system,
    this.onSelect,
    this.saved = true,
    required super.child,
    super.key,
  });

  final ValueChanged<Brightness> onToggle;
  final ThemeMode mode;
  final ValueChanged<ThemeMode>? onSelect;
  final bool saved;

  /// Show the destination theme, not a generic palette or settings icon.
  static Gr8Glyph toggleGlyph(Brightness current) =>
      current == Brightness.dark ? Gr8Glyph.sun : Gr8Glyph.moon;

  static BrandThemeControl? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BrandThemeControl>();

  @override
  bool updateShouldNotify(BrandThemeControl oldWidget) =>
      onToggle != oldWidget.onToggle ||
      mode != oldWidget.mode ||
      onSelect != oldWidget.onSelect ||
      saved != oldWidget.saved;
}
