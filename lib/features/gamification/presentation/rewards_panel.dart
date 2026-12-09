import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../domain/game_projection.dart';
import '../domain/rewards.dart';
import 'game_components.dart';
import 'game_surfaces.dart';
import 'learning_companion.dart';

enum _AchievementFilter { all, earned, next }

class RewardsPanel extends StatefulWidget {
  const RewardsPanel({required this.summary, this.onLearn, super.key});

  final RewardSummary summary;
  final VoidCallback? onLearn;

  @override
  State<RewardsPanel> createState() => _RewardsPanelState();
}

class _RewardsPanelState extends State<RewardsPanel> {
  _AchievementFilter _filter = _AchievementFilter.all;

  @override
  Widget build(BuildContext context) {
    final summary = widget.summary;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final viewport = MediaQuery.sizeOf(context).width;
    final earned = summary.achievements.where((a) => a.earned).length;
    final medals = {
      for (final medal in summary.game?.medals ?? const <MedalProgress>[])
        medal.achievementId: medal,
    };
    final items = summary.achievements.where(
      (a) => switch (_filter) {
        _AchievementFilter.all => true,
        _AchievementFilter.earned => a.earned,
        _AchievementFilter.next => !a.earned,
      },
    ).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: viewport >= 640 ? 20 : 16,
      children: [
        GameHero(
          key: const Key('reference-achievement-hero'),
          kicker: 'هر قدم ارزش داره',
          title: 'تالار افتخار من',
          subtitle:
              '${gameNumber(earned)} از ${gameNumber(summary.achievements.length)} نشان کسب شده',
          tone: GameHeroTone.achievement,
          progress: summary.achievements.isEmpty
              ? 0
              : earned / summary.achievements.length,
        ),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final (filter, label) in [
              (_AchievementFilter.all, 'همه نشان‌ها'),
              (_AchievementFilter.earned, 'کسب‌شده'),
              (_AchievementFilter.next, 'در مسیر'),
            ])
              Semantics(
                selected: _filter == filter,
                child: OutlinedButton(
                  key: ValueKey(filter),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: _filter == filter
                        ? colors.primaryContainer
                        : colors.surface,
                    foregroundColor: _filter == filter
                        ? colors.primary
                        : colors.onSurfaceVariant,
                    side: BorderSide(
                      color: _filter == filter
                          ? const Color(0xFFB5C4E4)
                          : colors.outlineVariant,
                    ),
                    shape: const StadiumBorder(),
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      vertical: 9,
                      horizontal: 13,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () => setState(() => _filter = filter),
                  child: Text(label),
                ),
              ),
          ],
        ),
        if (items.isEmpty)
          const _EmptyAchievements()
        else
          _AchievementGrid(
            children: [
              for (final item in items)
                _AchievementCard(
                  key: ValueKey('reference-achievement-${item.id}'),
                  item: item,
                  medal: medals[item.id],
                ),
            ],
          ),
        FilledButton(
          key: const Key('reference-achievement-learn'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: widget.onLearn,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(child: Text('ادامه یادگیری')),
              SizedBox(width: 6),
              Gr8Icon(Gr8Glyph.arrowLeft, size: 17),
            ],
          ),
        ),
        Text(
          'نشان‌ها از فعالیت تأییدشده حساب دریافت می‌شوند؛ '
          'دریافت تکراری پاداش وجود ندارد.',
          style: gameMuted(context)?.copyWith(fontSize: 13, height: 1.95),
        ),
      ],
    );
  }
}

class _AchievementGrid extends StatelessWidget {
  const _AchievementGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = largeText || constraints.maxWidth < 250
            ? 1
            : width >= 1024
            ? 3
            : 2;
        return Column(
          key: const Key('reference-achievement-grid'),
          spacing: 10,
          children: [
            for (var start = 0; start < children.length; start += columns)
              IntrinsicHeight(
                child: Row(
                  spacing: 10,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var index = start; index < start + columns; index++)
                      Expanded(
                        child: index < children.length
                            ? children[index]
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({
    required this.item,
    required this.medal,
    super.key,
  });

  final Achievement item;
  final MedalProgress? medal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = gameMuted(context)?.copyWith(fontSize: 10);
    final progress = medal;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: item.earned
              ? const Color(0xFFB5C4E4)
              : colors.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 7,
        children: [
          Center(
            child: GameMedal(
              key: ValueKey('reference-medal-${item.id}'),
              tone: progress?.tone ?? GameTone.mint,
              glyph: Gr8Glyph.trophy,
              earned: item.earned,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              item.title,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(
                fontSize: 13,
                height: 1.6,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 35),
            child: Text(
              item.description,
              textAlign: TextAlign.center,
              style: muted,
            ),
          ),
          const Spacer(),
          if (progress != null)
            LinearProgressIndicator(
              key: ValueKey('reference-medal-progress-${item.id}'),
              value: progress.progress / progress.target,
              minHeight: 5,
              borderRadius: BorderRadius.circular(100),
              color: BrandColors.primary,
              backgroundColor: colors.outlineVariant,
              semanticsLabel: 'پیشرفت ${item.title}',
            ),
          Text(
            item.earned
                ? 'کسب شده'
                : progress == null
                ? 'در مسیر'
                : '${gameNumber(progress.progress)} از ${gameNumber(progress.target)}',
            textAlign: TextAlign.center,
            style: item.earned
                ? muted?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  )
                : muted,
          ),
        ],
      ),
    );
  }
}

class _EmptyAchievements extends StatelessWidget {
  const _EmptyAchievements();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final compact = MediaQuery.sizeOf(context).width <= 600;
    return GameCard(
      key: const Key('reference-achievement-empty'),
      radius: 19,
      padding: compact ? 10 : 12,
      child: Row(
        children: [
          LearningCompanion(
            mood: CompanionMood.celebrate,
            size: compact ? 61 : 76,
          ),
          SizedBox(width: compact ? 9 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'همراه یادگیری GR8',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 9,
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'همه‌چیز سر جاشه',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontSize: 14,
                    height: 1.8,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    'در این دسته نشان دیگری وجود ندارد.',
                    style: gameMuted(context)?.copyWith(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
