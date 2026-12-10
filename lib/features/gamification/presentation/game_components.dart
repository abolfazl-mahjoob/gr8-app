import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/motion/gr8_motion.dart';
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

class GameCard extends StatefulWidget {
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
  State<GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<GameCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduced = Gr8Motion.reduced(context);
    return AnimatedScale(
      scale: !reduced && _pressed && widget.onTap != null ? .97 : 1,
      duration: reduced ? Duration.zero : Gr8Motion.pressDuration,
      curve: Gr8Motion.curve,
      child: Material(
        color: widget.color ?? colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(widget.radius),
          side: BorderSide(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: widget.onTap == null
              ? null
              : (value) => setState(() => _pressed = value),
          child: Padding(
            padding: EdgeInsets.all(widget.padding),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class GameBadge extends StatelessWidget {
  const GameBadge(
    this.glyph, {
    this.warm = false,
    this.mint = false,
    this.glyphSize = 21,
    super.key,
  });

  final Gr8Glyph glyph;
  final bool warm;
  final bool mint;
  final double glyphSize;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 39,
      height: 39,
      decoration: BoxDecoration(
        color: warm
            ? const Color(0xFFFFF6D8)
            : mint
            ? const Color(0xFFE8F5ED)
            : colors.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Gr8Icon(
        glyph,
        size: glyphSize,
        color: warm
            ? const Color(0xFF795300)
            : mint
            ? const Color(0xFF146C43)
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final narrow = constraints.maxWidth <= 340;
      final colors = Theme.of(context).colorScheme;
      final metricStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
        fontSize: narrow ? 12 : 16,
        height: 1.5,
        fontWeight: FontWeight.w700,
      );
      final metrics = [
        (Gr8Glyph.flame, rewards?.streakDays, 'روز', const Color(0xFFE29043)),
        (Gr8Glyph.zap, rewards?.xp, 'XP', const Color(0xFFD6AA39)),
        (Gr8Glyph.star, rewards?.level, 'سطح', colors.primary),
      ];
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: GameCard(
                key: const Key('reference-reward-hud'),
                padding: 0,
                onTap: onChallenges,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: narrow ? 3 : 5,
                    vertical: narrow ? 8 : 10,
                  ),
                  child: Row(
                    children: [
                      for (final (index, metric) in metrics.indexed)
                        Expanded(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: index == 0
                                  ? null
                                  : BorderDirectional(
                                      start: BorderSide(
                                        color: colors.outlineVariant,
                                      ),
                                    ),
                            ),
                            child: Semantics(
                              label: '${metric.$3} ${gameNumber(metric.$2)}',
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: narrow ? 2 : 5,
                                runSpacing: 4,
                                children: [
                                  Gr8Icon(
                                    metric.$1,
                                    size: narrow ? 15 : (index == 2 ? 20 : 21),
                                    color: metric.$4,
                                  ),
                                  Text(
                                    gameNumber(metric.$2),
                                    style: metricStyle,
                                  ),
                                  Text(
                                    metric.$3,
                                    style: gameMuted(
                                      context,
                                    )?.copyWith(fontSize: narrow ? 8 : 9),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(width: narrow ? 4 : 7),
            ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: narrow ? 43 : 56,
                maxWidth: 100,
              ),
              child: GameCard(
                padding: narrow ? 5 : 8,
                onTap: onShop,
                child: Center(
                  widthFactor: 1,
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: narrow ? 3 : 5,
                    children: [
                      Gr8Icon(
                        Gr8Glyph.gem,
                        size: narrow ? 15 : 20,
                        color: colors.primary,
                      ),
                      Text(
                        gameNumber(rewards?.gemBalance),
                        style: metricStyle?.copyWith(
                          fontSize: narrow ? 12 : 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class MissionCard extends StatelessWidget {
  const MissionCard({
    this.rewards,
    this.onQuest,
    this.showInteractionNote = false,
    super.key,
  });

  final RewardSummary? rewards;
  final ValueChanged<DailyQuestKind>? onQuest;
  final bool showInteractionNote;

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
      key: const Key('reference-daily-missions'),
      padding: MediaQuery.sizeOf(context).width <= 600 ? 12 : 15,
      radius: 21,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'یه قدم کوچیک هر روز',
                      style: gameMuted(context)?.copyWith(fontSize: 10),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'مأموریت‌های امروز',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: 19,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
              const GameBadge(Gr8Glyph.star, warm: true, glyphSize: 25),
            ],
          ),
          if (quests == null)
            Text(
              'مأموریت‌ها پس از دریافت وضعیت حساب نمایش داده می‌شوند.',
              style: gameMuted(context),
            )
          else ...[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 7,
              children: [
                Text(
                  '${gameNumber(done)} از ${gameNumber(quests.length)} مأموریت',
                  style: gameMuted(context)?.copyWith(fontSize: 10),
                ),
                if (bonus != null)
                  Text(
                    '${gameNumber(bonus)} XP پاداش تکمیل همه',
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            LinearProgressIndicator(
              value: quests.isEmpty ? 0 : done! / quests.length,
              minHeight: 7,
              borderRadius: BorderRadius.circular(100),
              color: BrandColors.primary,
              backgroundColor: colors.outlineVariant,
            ),
            for (final quest in quests) ...[
              GameCard(
                color: Theme.of(context).scaffoldBackgroundColor,
                padding: 10,
                radius: 13,
                onTap: quest.progress == quest.target || onQuest == null
                    ? null
                    : () => onQuest!(quest.kind),
                child: Row(
                  children: [
                    GameBadge(
                      switch (quest.kind) {
                        DailyQuestKind.practice => Gr8Glyph.clock,
                        DailyQuestKind.lesson => Gr8Glyph.bookOpen,
                        DailyQuestKind.note => Gr8Glyph.note,
                      },
                      warm: quest.kind == DailyQuestKind.note,
                      glyphSize: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            quest.title,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(fontSize: 12, height: 1.7),
                          ),
                          Text(
                            '${gameNumber(quest.progress)} از ${gameNumber(quest.target)}',
                            style: gameMuted(context)?.copyWith(fontSize: 10),
                          ),
                          const SizedBox(height: 5),
                          LinearProgressIndicator(
                            value: quest.progress / quest.target,
                            minHeight: 5,
                            borderRadius: BorderRadius.circular(100),
                            color: BrandColors.primary,
                            backgroundColor: colors.outlineVariant,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (quest.progress == quest.target)
                      Gr8Icon(
                        Gr8Glyph.check,
                        size: 20,
                        color: colors.onSurfaceVariant,
                      )
                    else if (onQuest != null)
                      Gr8Icon(
                        Gr8Glyph.chevronLeft,
                        size: 20,
                        color: colors.onSurfaceVariant,
                      ),
                  ],
                ),
              ),
            ],
          ],
          if (goal != null) ...[
            Text(
              'هدف روزانه انتخابی: ${gameNumber(goal)} دقیقه.',
              style: gameMuted(context)?.copyWith(fontSize: 12, height: 1.9),
            ),
          ],
          if (showInteractionNote)
            Text(
              'مأموریت‌ها با انجام تعامل آموزشی کامل می‌شوند، '
              'نه کلیک مستقیم روی تیک.',
              style: gameMuted(context)?.copyWith(fontSize: 12, height: 1.9),
            ),
        ],
      ),
    );
  }
}
