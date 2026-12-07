import 'package:flutter/material.dart';

import '../components/gr8_icon.dart';

/// The app owns the theme preference; surfaces only request a change.
class BrandThemeControl extends InheritedWidget {
  const BrandThemeControl({
    required this.onToggle,
    required super.child,
    super.key,
  });

  final ValueChanged<Brightness> onToggle;

  /// Show the destination theme, not a generic palette or settings icon.
  static Gr8Glyph toggleGlyph(Brightness current) => current == Brightness.dark
      ? Gr8Glyph.sun
      : Gr8Glyph.moon;

  static BrandThemeControl? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BrandThemeControl>();

  @override
  bool updateShouldNotify(BrandThemeControl oldWidget) =>
      onToggle != oldWidget.onToggle;
}
