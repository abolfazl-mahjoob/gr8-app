import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/tokens/brand_assets.dart';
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
    final (background, foreground, muted) = switch (tone) {
      GameHeroTone.achievement => (
        theme.colorScheme.primaryContainer,
        theme.colorScheme.onPrimaryContainer,
        theme.colorScheme.onPrimaryContainer,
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
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: foreground,
                fontFamily: BrandAssets.enabled
                    ? BrandAssets.displayFamily
                    : null,
                fontSize: compact ? 20 : 23,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
            if (progress != null) ...[
              const SizedBox(height: 9),
              LinearProgressIndicator(value: progress),
            ],
          ],
        );
        final companion = LearningCompanion(
          mood: mood,
          size: compact || largeText ? 76 : 104,
        );
        return GameCard(
          color: background,
          radius: tone == GameHeroTone.message ? 19 : 23,
          padding: compact ? 13 : 17,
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
                    const SizedBox(width: 12),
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
    final (background, foreground, border) = switch (tone) {
      GameTone.lilac => (
        const Color(0xFFE9E2FA),
        const Color(0xFF554472),
        const Color(0xFFD5C9EC),
      ),
      GameTone.peach => (
        const Color(0xFFFBE6D7),
        const Color(0xFF82522F),
        const Color(0xFFEBCCB7),
      ),
      GameTone.butter => (
        const Color(0xFFFAEDC7),
        const Color(0xFF82602E),
        const Color(0xFFEBDBA5),
      ),
      GameTone.mint => (
        Theme.of(context).colorScheme.primaryContainer,
        Theme.of(context).colorScheme.onPrimaryContainer,
        Theme.of(context).colorScheme.outlineVariant,
      ),
    };
    return Opacity(
      opacity: earned || frame ? 1 : .65,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: frame ? 76 : 64,
            height: frame ? 76 : 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background,
              border: Border.all(color: border, width: frame ? 4 : 2),
              borderRadius: BorderRadius.circular(frame ? 26 : 22),
              boxShadow: [BoxShadow(color: border, offset: const Offset(0, 4))],
            ),
            child: Gr8Icon(glyph, size: frame ? 36 : 30, color: foreground),
          ),
          if (earned && !frame)
            PositionedDirectional(
              bottom: -3,
              end: -3,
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
      ),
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
