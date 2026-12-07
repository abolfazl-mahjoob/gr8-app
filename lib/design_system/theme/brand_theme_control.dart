import 'package:flutter/material.dart';

/// The app owns the theme preference; surfaces only request a change.
class BrandThemeControl extends InheritedWidget {
  const BrandThemeControl({
    required this.onToggle,
    required super.child,
    super.key,
  });

  final ValueChanged<Brightness> onToggle;

  static BrandThemeControl? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BrandThemeControl>();

  @override
  bool updateShouldNotify(BrandThemeControl oldWidget) =>
      onToggle != oldWidget.onToggle;
}
