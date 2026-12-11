import 'package:flutter/material.dart';

import '../tokens/brand_assets.dart';

class Gr8BrandMark extends StatelessWidget {
  const Gr8BrandMark({
    this.width = 82,
    this.symbol = false,
    this.onDarkSurface = false,
    super.key,
  });

  final double width;
  final bool symbol;
  final bool onDarkSurface;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = onDarkSurface || theme.brightness == Brightness.dark;
    final physicalWidth = width * MediaQuery.devicePixelRatioOf(context);
    // Decode the public artwork near its display size, sharing cache buckets.
    final cacheWidth = ((physicalWidth / 64).ceil() * 64)
        .clamp(64, 1024)
        .toInt();
    return SizedBox(
      width: width,
      height: symbol ? width : width * 1008 / 1260,
      child: Image.asset(
        symbol ? BrandAssets.icon : BrandAssets.lightLogo,
        fit: BoxFit.contain,
        cacheWidth: cacheWidth,
        color: dark ? Colors.white : null,
        colorBlendMode: dark ? BlendMode.srcIn : null,
        semanticLabel: 'GR8 Academy',
      ),
    );
  }
}
