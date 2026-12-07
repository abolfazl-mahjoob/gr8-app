import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_brand_mark.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/layouts/gr8_workspace.dart';
import '../../../design_system/tokens/brand_metrics.dart';

/// One branded card at every width, with no promotional split-screen.
class IdentityLayout extends StatelessWidget {
  const IdentityLayout({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Gr8Workspace(
    title: 'ورود به حساب',
    child: Card(
      key: const Key('identity-form-card'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Center(
              child: Gr8BrandMark(
                key: Key('identity-brand-signature'),
                width: 96,
                symbol: true,
              ),
            ),
            const SizedBox(height: BrandMetrics.spaceSmall),
            child,
          ],
        ),
      ),
    ),
  );
}

class IdentityField extends StatelessWidget {
  const IdentityField({
    required this.label,
    required this.child,
    super.key,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 5),
      Semantics(
        label: label,
        child: Directionality(textDirection: TextDirection.ltr, child: child),
      ),
    ],
  );
}

class IdentityNotice extends StatelessWidget {
  const IdentityNotice({
    required this.message,
    this.isError = false,
    super.key,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = isError
        ? colors.onErrorContainer
        : colors.onPrimaryContainer;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isError ? colors.errorContainer : colors.primaryContainer,
          borderRadius: BorderRadius.circular(BrandMetrics.radiusMedium),
        ),
        child: Padding(
          padding: const EdgeInsets.all(BrandMetrics.spaceMedium),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Gr8Icon(
                isError ? Gr8Glyph.circleAlert : Gr8Glyph.info,
                color: foreground,
              ),
              const SizedBox(width: BrandMetrics.spaceSmall),
              Expanded(
                child: Text(message, style: TextStyle(color: foreground)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
