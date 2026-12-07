import 'package:flutter/material.dart';

import '../tokens/brand_assets.dart';

class Gr8BrandMark extends StatelessWidget {
  const Gr8BrandMark({this.width = 82, this.symbol = false, super.key});

  final double width;
  final bool symbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return SizedBox(
      width: width,
      height: symbol ? width : width * 219 / 384,
      child: Center(
        child: BrandAssets.enabled
            ? Image.asset(
                symbol
                    ? BrandAssets.icon
                    : dark
                    ? BrandAssets.darkLogo
                    : BrandAssets.lightLogo,
                fit: BoxFit.contain,
                semanticLabel: 'GR8 Academy',
              )
            : Text(
                'GR8',
                textDirection: TextDirection.ltr,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w900,
                ),
              ),
      ),
    );
  }
}
