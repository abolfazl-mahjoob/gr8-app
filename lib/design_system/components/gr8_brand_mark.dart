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
    return SizedBox(
      width: width,
      height: symbol ? width : width * 1008 / 1260,
      child: Image.asset(
        symbol ? BrandAssets.icon : BrandAssets.lightLogo,
        fit: BoxFit.contain,
        color: dark ? Colors.white : null,
        colorBlendMode: dark ? BlendMode.srcIn : null,
        semanticLabel: 'GR8 Academy',
      ),
    );
  }
}
