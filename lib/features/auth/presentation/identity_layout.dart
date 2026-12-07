import 'package:flutter/material.dart';

import '../../../design_system/tokens/brand_metrics.dart';

/// P02 adaptive composition. The form remains a single scrollable focus order.
class IdentityLayout extends StatelessWidget {
  const IdentityLayout({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1024;
            final form = ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(
                    constraints.maxWidth < 400
                        ? BrandMetrics.spaceMedium
                        : BrandMetrics.spaceLarge,
                  ),
                  child: child,
                ),
              ),
            );
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(BrandMetrics.spaceMedium),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Expanded(child: _IdentityBrandPanel()),
                            const SizedBox(width: BrandMetrics.spaceLarge),
                            Expanded(child: Center(child: form)),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'GR8',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: BrandMetrics.spaceMedium),
                            form,
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _IdentityBrandPanel extends StatelessWidget {
  const _IdentityBrandPanel();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      key: const Key('identity-brand-panel'),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(BrandMetrics.radiusLarge),
      ),
      child: Padding(
        padding: const EdgeInsets.all(BrandMetrics.spaceLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'GR8',
              style: theme.textTheme.displayMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: BrandMetrics.spaceLarge),
            Icon(Icons.school_outlined, size: 64, color: colors.primary),
            const SizedBox(height: BrandMetrics.spaceLarge),
            Text(
              'یادگیری، قدم بعدی شماست.',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: BrandMetrics.spaceMedium),
            Text(
              'یک حساب برای همراهی در مسیر یادگیری.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
          ],
        ),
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
              Icon(
                isError ? Icons.error_outline : Icons.info_outline,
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
