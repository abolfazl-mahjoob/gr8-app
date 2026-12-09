import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_brand_mark.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/theme/brand_theme_control.dart';
import '../../../design_system/tokens/brand_assets.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../../../design_system/tokens/brand_metrics.dart';

/// Authentication has its own restrained chrome, not the learning workspace.
class IdentityLayout extends StatelessWidget {
  const IdentityLayout({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topRight,
            radius: 1.15,
            colors: [
              colors.primaryContainer.withValues(alpha: 0.6),
              Theme.of(context).scaffoldBackgroundColor,
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final inset = constraints.maxWidth < 360 ? 12.0 : 16.0;
              final desktop =
                  constraints.maxWidth >= BrandMetrics.expandedWidth;
              final paired =
                  desktop && MediaQuery.textScalerOf(context).scale(16) <= 24;
              final cardWidth = math.min(
                constraints.maxWidth - 2 * inset,
                desktop ? 424.0 : 560.0,
              );
              final form = SizedBox(
                width: cardWidth,
                child: Card(
                  key: const Key('identity-form-card'),
                  shape: paired ? const RoundedRectangleBorder() : null,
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
              );
              final composition = paired
                  ? _DesktopIdentityComposition(form: form)
                  : form;
              return SingleChildScrollView(
                padding: EdgeInsets.all(inset),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0.0, constraints.maxHeight - 2 * inset),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const _IdentityHeader(),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: KeyedSubtree(
                            key: const Key('identity-content-group'),
                            child: composition,
                          ),
                        ),
                      ),
                      _IdentityFooter(compact: constraints.maxWidth < 360),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A single, joined desktop composition with equal-height surfaces.
class _DesktopIdentityComposition extends StatelessWidget {
  const _DesktopIdentityComposition({required this.form});

  final Widget form;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    const radius = BorderRadius.all(Radius.circular(24));
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.26 : 0.10),
            blurRadius: 48,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: IntrinsicHeight(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [form, const _DesktopBrandPanel()],
          ),
        ),
      ),
    );
  }
}

/// Editorial companion: brand typography and native, noninteractive artwork.
class _DesktopBrandPanel extends StatelessWidget {
  const _DesktopBrandPanel();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const Key('identity-desktop-brand-panel'),
      width: 440,
      constraints: const BoxConstraints(minHeight: 500),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF0C1738), Color(0xFF172F75), Color(0xFF123DC5)],
          stops: [0, 0.57, 1],
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: ExcludeSemantics(
              child: CustomPaint(painter: _BrandOrbitPainter()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(36),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 22,
                          height: 3,
                          decoration: BoxDecoration(
                            color: BrandColors.accent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'فضای یادگیری تو',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: BrandColors.soft,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'هر روز،\nیک قدم جلوتر.',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: 36,
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        fontFamily: BrandAssets.enabled
                            ? BrandAssets.displayFamily
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'مسیر یادگیری‌ات از همین‌جا ادامه پیدا می‌کند.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: BrandColors.soft,
                        height: 1.9,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const SizedBox(
                  height: 184,
                  width: double.infinity,
                  child: Center(
                    child: Gr8BrandMark(width: 164, onDarkSurface: true),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 1,
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'LEARN · GROW',
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontFamily: BrandAssets.enabled
                            ? BrandAssets.numberFamily
                            : null,
                        fontFamilyFallback: BrandAssets.latinFallback,
                        letterSpacing: 1.8,
                        color: BrandColors.soft,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Low-contrast orbital lines and soft light, entirely native vector paint.
class _BrandOrbitPainter extends CustomPainter {
  const _BrandOrbitPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.48, size.height * 0.72);
    final halo = Rect.fromCircle(center: center, radius: size.width * 0.68);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x4D4C79FF), Color(0x004C79FF)],
        ).createShader(halo),
    );
    final ring = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.45);
    for (final radius in [102.0, 136.0, 172.0, 210.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: radius * 2.4,
          height: radius * 1.45,
        ),
        ring,
      );
    }
    canvas.restore();
    final dots = Paint()..color = BrandColors.accent.withValues(alpha: 0.9);
    canvas.drawCircle(Offset(size.width * 0.12, size.height * 0.62), 3, dots);
    canvas.drawCircle(Offset(size.width * 0.86, size.height * 0.83), 2, dots);
  }

  @override
  bool shouldRepaint(_BrandOrbitPainter oldDelegate) => false;
}

class _IdentityHeader extends StatelessWidget {
  const _IdentityHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final control = BrandThemeControl.maybeOf(context);
    return ConstrainedBox(
      key: const Key('identity-header'),
      constraints: const BoxConstraints(maxWidth: 1040, minHeight: 64),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              const SizedBox(
                height: 48,
                child: Gr8BrandMark(key: Key('identity-logo'), width: 84),
              ),
              const Spacer(),
              if (control != null)
                IconButton(
                  tooltip: 'تغییر پوسته',
                  onPressed: () => control.onToggle(theme.brightness),
                  icon: Gr8Icon(
                    BrandThemeControl.toggleGlyph(theme.brightness),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IdentityFooter extends StatelessWidget {
  const _IdentityFooter({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    return ConstrainedBox(
      key: const Key('identity-footer'),
      constraints: const BoxConstraints(maxWidth: 1040, minHeight: 64),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                Text(
                  compact ? 'همراه یادگیری' : 'یادگیری، هر جا و هر زمان',
                  style: muted,
                ),
                if (!compact) ...[
                  Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Text(
                    'GR8 Academy',
                    textDirection: TextDirection.ltr,
                    style: muted?.copyWith(
                      fontFamily: BrandAssets.enabled
                          ? BrandAssets.numberFamily
                          : null,
                      fontFamilyFallback: BrandAssets.latinFallback,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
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
