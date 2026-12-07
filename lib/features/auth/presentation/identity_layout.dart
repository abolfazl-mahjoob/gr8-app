import 'package:flutter/material.dart';

import '../../../design_system/tokens/brand_metrics.dart';

/// The native content surface mirrors the learning app's adaptive content
/// geometry. Only routes implemented and authorized by the client are shown.
class IdentityWorkspace extends StatelessWidget {
  const IdentityWorkspace({
    required this.child,
    this.title,
    this.leading,
    this.actions,
    super.key,
  });

  final Widget child;
  final String? title;
  final Widget? leading;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: title == null
        ? null
        : AppBar(
            title: Text(title!),
            toolbarHeight: MediaQuery.sizeOf(context).width >= 1024 ? 72 : 64,
            leading: leading,
            actions: actions,
          ),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final padding = width >= 1024
              ? 32.0
              : width >= 640
              ? 24.0
              : width < 360
              ? 12.0
              : 16.0;
          return SingleChildScrollView(
            padding: EdgeInsets.all(padding),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: SizedBox(width: double.infinity, child: child),
              ),
            ),
          );
        },
      ),
    ),
  );
}

/// One branded card at every width, with no promotional split-screen.
class IdentityLayout extends StatelessWidget {
  const IdentityLayout({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => IdentityWorkspace(
    title: 'ورود به حساب',
    child: Card(
      key: const Key('identity-form-card'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Center(child: _BrandSignature()),
            const SizedBox(height: BrandMetrics.spaceSmall),
            child,
          ],
        ),
      ),
    ),
  );
}

/// Text signature until the original brand artwork is cleared for packaging.
class _BrandSignature extends StatelessWidget {
  const _BrandSignature();

  @override
  Widget build(BuildContext context) => SizedBox(
    key: const Key('identity-brand-signature'),
    width: 96,
    height: 96,
    child: Center(
      child: Text(
        'GR8',
        textDirection: TextDirection.ltr,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w900,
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
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: child,
        ),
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
              Icon(
                isError ? Icons.error_outline : Icons.info_outline,
                color: foreground,
              ),
              const SizedBox(width: BrandMetrics.spaceSmall),
              Expanded(child: Text(message, style: TextStyle(color: foreground))),
            ],
          ),
        ),
      ),
    );
  }
}
