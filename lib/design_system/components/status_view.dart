import 'package:flutter/material.dart';

import '../tokens/brand_metrics.dart';
import 'gr8_brand_mark.dart';

/// Accessible, scroll-safe presentation of a short status message.
class StatusView extends StatelessWidget {
  const StatusView({
    required this.message,
    this.loading = false,
    this.showBrand = false,
    super.key,
  });

  final String message;
  final bool loading;
  final bool showBrand;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(BrandMetrics.spaceLarge),
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showBrand) ...[
                const Gr8BrandMark(width: 132),
                const SizedBox(height: BrandMetrics.spaceLarge),
              ],
              if (loading) ...[
                const ExcludeSemantics(child: CircularProgressIndicator()),
                const SizedBox(height: BrandMetrics.spaceMedium),
              ],
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
