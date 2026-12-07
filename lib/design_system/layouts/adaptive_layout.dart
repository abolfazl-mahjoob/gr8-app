import 'package:flutter/material.dart';

import '../tokens/brand_metrics.dart';

/// Shared viewport classes used throughout the learning experience.
enum LayoutWidth {
  compact,
  medium,
  expanded;

  static LayoutWidth fromWidth(double width) {
    if (width < BrandMetrics.compactWidth) return compact;
    if (width < BrandMetrics.expandedWidth) return medium;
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
