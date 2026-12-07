import 'package:flutter/material.dart';

/// Width classes are layout mechanics, not product-specific design tokens.
enum LayoutWidth {
  compact,
  medium,
  expanded;

  static LayoutWidth fromWidth(double width) {
    if (width < 600) return compact;
    if (width < 1024) return medium;
    return expanded;
  }
}

/// Resolves available space locally, including desktop window resizing.
class AdaptiveLayout extends StatelessWidget {
  const AdaptiveLayout({required this.builder, super.key});

  final Widget Function(BuildContext, LayoutWidth) builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        return builder(context, LayoutWidth.fromWidth(width));
      },
    );
  }
}
