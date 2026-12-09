import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/tokens/brand_assets.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../domain/game_projection.dart';
import 'game_components.dart';
import 'learning_companion.dart';

enum GameHeroTone { achievement, social, league, message }

/// Shared surfaces projected from the deployed ap-* CSS. Light pastel
/// hero/medal colors intentionally remain legible in both theme modes.
class GameHero extends StatelessWidget {
  const GameHero({
    required this.kicker,
    required this.title,
    required this.subtitle,
    this.mood = CompanionMood.celebrate,
    this.tone = GameHeroTone.social,
    this.progress,
    super.key,
  });

  final String kicker;
  final String title;
  final String subtitle;
  final CompanionMood mood;
  final GameHeroTone tone;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final achievement = tone == GameHeroTone.achievement;
    final compactAchievement = MediaQuery.sizeOf(context).width <= 600;
    final (background, foreground, muted) = switch (tone) {
      GameHeroTone.achievement => (
        BrandColors.soft,
        BrandColors.ink,
        BrandColors.muted,
      ),
      GameHeroTone.social => (
        const Color(0xFFF3EDFB),
        const Color(0xFF554472),
        const Color(0xFF78658F),
      ),
      GameHeroTone.league => (
        const Color(0xFFFFF1D3),
        const Color(0xFF82602E),
        const Color(0xFF876C3B),
      ),
      GameHeroTone.message => (
        theme.colorScheme.surface,
        theme.colorScheme.onSurface,
        theme.colorScheme.onSurfaceVariant,
      ),
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 460;
        final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kicker,
              style: theme.textTheme.bodySmall?.copyWith(
                color: muted,
                fontSize: achievement ? 10 : null,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: foreground,
                fontFamily: !achievement && BrandAssets.enabled
                    ? BrandAssets.displayFamily
                    : null,
                fontSize: achievement
                    ? (compactAchievement ? 20 : 22)
                    : (compact ? 20 : 23),
                height: achievement ? 1.6 : null,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: muted,
                fontSize: achievement ? 11 : null,
              ),
            ),
            if (progress != null) ...[
              SizedBox(height: achievement ? 10 : 9),
              LinearProgressIndicator(
                key: achievement
                    ? const Key('reference-achievement-total-progress')
                    : null,
                value: progress,
                minHeight: achievement ? 7 : null,
                borderRadius: achievement ? BorderRadius.circular(100) : null,
                color: achievement ? BrandColors.primary : null,
                backgroundColor: achievement ? BrandColors.soft : null,
              ),
            ],
          ],
        );
        final companion = LearningCompanion(
          mood: mood,
          key: achievement
              ? const Key('reference-achievement-companion')
              : null,
          size: achievement
              ? (compactAchievement ? 80 : 104)
              : (compact || largeText ? 76 : 104),
        );
        return GameCard(
          color: background,
          radius: tone == GameHeroTone.message ? 19 : 23,
          padding: achievement
              ? (compactAchievement ? 13 : 17)
              : (compact ? 13 : 17),
          child: largeText
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: companion),
                    copy,
                  ],
                )
              : Row(
                  children: [
                    companion,
                    SizedBox(
                      width: achievement ? (compactAchievement ? 9 : 15) : 12,
                    ),
                    Expanded(child: copy),
                  ],
                ),
        );
      },
    );
  }
}

class GameSectionCard extends StatelessWidget {
  const GameSectionCard({
    required this.kicker,
    required this.title,
    required this.glyph,
    required this.children,
    this.warm = false,
    super.key,
  });

  final String kicker;
  final String title;
  final Gr8Glyph glyph;
  final List<Widget> children;
  final bool warm;

  @override
  Widget build(BuildContext context) => GameCard(
    padding: 15,
    radius: 21,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(kicker, style: gameMuted(context)),
                  Text(title, style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
            ),
            GameBadge(glyph, warm: warm),
          ],
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );
}

class GameLink extends StatelessWidget {
  const GameLink({
    required this.title,
    required this.subtitle,
    required this.glyph,
    required this.onTap,
    this.warm = false,
    super.key,
  });

  final String title;
  final String subtitle;
  final Gr8Glyph glyph;
  final VoidCallback? onTap;
  final bool warm;

  @override
  Widget build(BuildContext context) => GameCard(
    radius: 16,
    padding: 11,
    onTap: onTap,
    child: Row(
      children: [
        GameBadge(glyph, warm: warm),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.labelLarge),
              Text(subtitle, style: gameMuted(context)),
            ],
          ),
        ),
        if (onTap != null) const Gr8Icon(Gr8Glyph.chevronLeft, size: 18),
      ],
    ),
  );
}

class GameMedal extends StatelessWidget {
  const GameMedal({
    required this.tone,
    required this.glyph,
    this.earned = true,
    this.frame = false,
    super.key,
  });

  final GameTone tone;
  final Gr8Glyph glyph;
  final bool earned;
  final bool frame;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 600;
    final (background, foreground, border) = switch (tone) {
      GameTone.lilac => (
        const Color(0xFFE9E2FA),
        frame ? const Color(0xFF554472) : const Color(0xFF8D7AB5),
        const Color(0xFFD5C9EC),
      ),
      GameTone.peach => (
        const Color(0xFFFBE6D7),
        frame ? const Color(0xFF82522F) : const Color(0xFFB27C53),
        const Color(0xFFEBCCB7),
      ),
      GameTone.butter => (
        const Color(0xFFFAEDC7),
        frame ? const Color(0xFF82602E) : const Color(0xFFA78A43),
        const Color(0xFFEBDBA5),
      ),
      GameTone.mint => (
        frame
            ? Theme.of(context).colorScheme.primaryContainer
            : BrandColors.soft,
        frame
            ? Theme.of(context).colorScheme.onPrimaryContainer
            : BrandColors.muted,
        frame ? Theme.of(context).colorScheme.outlineVariant : BrandColors.line,
      ),
    };
    final medal = Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: frame ? 76 : (compact ? 58 : 64),
          height: frame ? 76 : (compact ? 58 : 64),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background,
            border: Border.all(color: border, width: frame ? 4 : 2),
            borderRadius: BorderRadius.circular(
              frame ? 26 : (compact ? 19 : 22),
            ),
            boxShadow: [
              BoxShadow(
                color: !frame && tone == GameTone.mint
                    ? BrandColors.darkLine
                    : border,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Gr8Icon(glyph, size: frame ? 36 : 30, color: foreground),
        ),
        if (earned && !frame)
          PositionedDirectional(
            bottom: -5,
            end: -5,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Gr8Icon(
                Gr8Glyph.check,
                size: 12,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
            ),
          ),
      ],
    );
    if (earned || frame) return medal;
    // CSS saturate(.42), preserving opacity and the card layout.
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        .54354,
        .4147,
        .04176,
        0,
        0,
        .12354,
        .8347,
        .04176,
        0,
        0,
        .12354,
        .4147,
        .46176,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
      ]),
      child: medal,
    );
  }
}

/// Width-driven grid with intrinsic item heights for RTL and large text.
class GameGrid extends StatelessWidget {
  const GameGrid({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
      final columns = largeText || constraints.maxWidth < 270
          ? 1
          : constraints.maxWidth >= 700
          ? 3
          : 2;
      final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}
