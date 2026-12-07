import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/tokens/brand_metrics.dart';

/// Authentication is a standalone surface, not the learning workspace.
class IdentityLayout extends StatelessWidget {
  const IdentityLayout({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final inset = constraints.maxWidth < 360 ? 12.0 : 16.0;
          return SingleChildScrollView(
            padding: EdgeInsets.all(inset),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0.0, constraints.maxHeight - 2 * inset),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: SizedBox(
                    width: double.infinity,
                    child: Card(
                      key: const Key('identity-form-card'),
                      child: Padding(
                        padding: EdgeInsets.all(
                          constraints.maxWidth < 360
                              ? 13
                              : constraints.maxWidth >= 768
                              ? 28
                              : 18,
                        ),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class IdentityField extends StatelessWidget {
  const IdentityField({required this.label, required this.child, super.key});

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
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      const SizedBox(height: 7),
      Semantics(
        label: label,
        child: Directionality(textDirection: TextDirection.ltr, child: child),
      ),
    ],
  );
}

class IdentityProgress extends StatelessWidget {
  const IdentityProgress({required this.step, super.key});

  final int step;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: 'مراحل ورود',
      value: '$step از ۳',
      child: Row(
        children: [
          for (var index = 1; index <= 3; index++) ...[
            if (index > 1) const SizedBox(width: 7),
            Expanded(
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  color: index == step
                      ? colors.primary
                      : colors.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class IdentityFormIcon extends StatelessWidget {
  const IdentityFormIcon({required this.glyph, super.key});

  final Gr8Glyph glyph;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(BrandMetrics.radiusMedium),
      ),
      child: SizedBox.square(
        dimension: 44,
        child: Center(child: Gr8Icon(glyph, color: colors.primary, size: 26)),
      ),
    );
  }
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
