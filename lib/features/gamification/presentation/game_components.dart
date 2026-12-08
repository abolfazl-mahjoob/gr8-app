import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../domain/rewards.dart';

String gameNumber(int? value) => value == null
    ? '—'
    : value.toString().split('').map((digit) {
        final index = int.tryParse(digit);
        return index == null ? digit : '۰۱۲۳۴۵۶۷۸۹'[index];
      }).join();

TextStyle? gameMuted(BuildContext context) => Theme.of(context)
    .textTheme
    .bodySmall
    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

class GameCard extends StatelessWidget {
  const GameCard({
    required this.child,
    this.onTap,
    this.color,
    this.padding = 13,
    this.radius = 17,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final double padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: color ?? colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: EdgeInsets.all(padding), child: child),
      ),
    );
  }
}

class GameBadge extends StatelessWidget {
  const GameBadge(this.glyph, {this.warm = false, super.key});

  final Gr8Glyph glyph;
  final bool warm;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 39,
      height: 39,
      decoration: BoxDecoration(
        color: warm
            ? BrandColors.accent.withValues(alpha: .22)
            : colors.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Gr8Icon(
        glyph,
        size: 21,
        color: warm
            ? (Theme.of(context).brightness == Brightness.dark
                  ? BrandColors.accent
                  : const Color(0xFF8A6100))
            : colors.primary,
      ),
    );
  }
}

class RewardHud extends StatelessWidget {
  const RewardHud({this.rewards, this.onChallenges, this.onShop, super.key});

  final RewardSummary? rewards;
  final VoidCallback? onChallenges;
  final VoidCallback? onShop;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(
        child: GameCard(
          padding: 8,
          onTap: onChallenges,
          child: Row(
            children: [
              for (final metric in [
                (
                  Gr8Glyph.flame,
                  rewards?.streakDays,
                  'روز',
                  const Color(0xFFE29043),
                ),
                (Gr8Glyph.zap, rewards?.xp, 'XP', const Color(0xFFD6AA39)),
                (
                  Gr8Glyph.star,
                  rewards?.level,
                  'سطح',
                  Theme.of(context).colorScheme.primary,
                ),
              ])
                Expanded(
                  child: Semantics(
                    label: '${metric.$3} ${gameNumber(metric.$2)}',
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        Gr8Icon(metric.$1, size: 18, color: metric.$4),
                        Text(
                          gameNumber(metric.$2),
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        Text(metric.$3, style: gameMuted(context)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(width: 7),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 100),
        child: GameCard(
          padding: 8,
          onTap: onShop,
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              Gr8Icon(
                Gr8Glyph.gem,
                color: Theme.of(context).colorScheme.primary,
              ),
              Text(gameNumber(rewards?.gemBalance)),
            ],
          ),
        ),
      ),
    ],
  );
}

class MissionCard extends StatelessWidget {
  const MissionCard({this.rewards, this.onQuest, super.key});

  final RewardSummary? rewards;
  final ValueChanged<DailyQuestKind>? onQuest;

  @override
  Widget build(BuildContext context) {
    final quests = rewards?.dailyQuests;
    final goal = rewards?.dailyGoalMinutes;
    final bonus = rewards?.dailyQuestBonusXp;
    final done = quests
        ?.where((quest) => quest.progress == quest.target)
        .length;
    final colors = Theme.of(context).colorScheme;
    return GameCard(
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
                    Text('یه قدم کوچیک هر روز', style: gameMuted(context)),
                    Text(
                      'مأموریت‌های امروز',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ),
              ),
              const GameBadge(Gr8Glyph.star, warm: true),
            ],
          ),
          const SizedBox(height: 12),
          if (quests == null)
            Text(
              'مأموریت‌ها پس از دریافت وضعیت حساب نمایش داده می‌شوند.',
              style: gameMuted(context),
            )
          else ...[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              children: [
                Text(
                  '${gameNumber(done)} از ${gameNumber(quests.length)} مأموریت',
                ),
                if (bonus != null)
                  Text(
                    '${gameNumber(bonus)} XP پاداش تکمیل همه',
                    style: TextStyle(color: colors.primary),
                  ),
              ],
            ),
            const SizedBox(height: 7),
            LinearProgressIndicator(
              value: quests.isEmpty ? 0 : done! / quests.length,
            ),
            for (final quest in quests) ...[
              const SizedBox(height: 9),
              GameCard(
                color: Theme.of(context).scaffoldBackgroundColor,
                padding: 10,
                radius: 13,
                onTap: quest.progress == quest.target || onQuest == null
                    ? null
                    : () => onQuest!(quest.kind),
                child: Row(
                  children: [
                    GameBadge(switch (quest.kind) {
                      DailyQuestKind.practice => Gr8Glyph.clock,
                      DailyQuestKind.lesson => Gr8Glyph.bookOpen,
                      DailyQuestKind.note => Gr8Glyph.note,
                    }, warm: quest.kind == DailyQuestKind.note),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            quest.title,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          Text(
                            '${gameNumber(quest.progress)} از ${gameNumber(quest.target)}',
                            style: gameMuted(context),
                          ),
                          const SizedBox(height: 5),
                          LinearProgressIndicator(
                            value: quest.progress / quest.target,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (quest.progress == quest.target)
                      Gr8Icon(Gr8Glyph.check, color: colors.onSurfaceVariant)
                    else if (onQuest != null)
                      Gr8Icon(
                        Gr8Glyph.chevronLeft,
                        color: colors.onSurfaceVariant,
                      ),
                  ],
                ),
              ),
            ],
          ],
          if (goal != null) ...[
            const SizedBox(height: 10),
            Text(
              'هدف روزانه انتخابی: ${gameNumber(goal)} دقیقه.',
              style: gameMuted(context),
            ),
          ],
        ],
      ),
    );
  }
}
