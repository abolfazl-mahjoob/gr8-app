import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../domain/game_projection.dart';
import '../domain/rewards.dart';
import 'game_components.dart';
import 'game_surfaces.dart';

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
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameHero(
          kicker: 'هر قدم ارزش داره',
          title: 'تالار افتخار من',
          subtitle:
              '${gameNumber(earned)} از ${gameNumber(summary.achievements.length)} نشان کسب شده',
          tone: GameHeroTone.achievement,
          progress: summary.achievements.isEmpty
              ? 0
              : earned / summary.achievements.length,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 7,
          runSpacing: 6,
          children: [
            for (final (filter, label) in [
              (_AchievementFilter.all, 'همه نشان‌ها'),
              (_AchievementFilter.earned, 'کسب‌شده'),
              (_AchievementFilter.next, 'در مسیر'),
            ])
              ChoiceChip(
                key: ValueKey(filter),
                label: Text(label),
                selected: _filter == filter,
                onSelected: (_) => setState(() => _filter = filter),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          const GameHero(
            kicker: 'همراه یادگیری GR8',
            title: 'همه‌چیز سر جاشه',
            subtitle: 'در این دسته نشانی برای نمایش وجود ندارد.',
            tone: GameHeroTone.message,
          )
        else
          GameGrid(
            children: [
              for (final item in items)
                GameCard(
                  radius: 19,
                  padding: 15,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: GameMedal(
                          tone: medals[item.id]?.tone ?? GameTone.mint,
                          glyph: Gr8Glyph.trophy,
                          earned: item.earned,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      Text(
                        item.description,
                        textAlign: TextAlign.center,
                        style: gameMuted(context),
                      ),
                      const SizedBox(height: 8),
                      if (medals[item.id] case final medal?) ...[
                        LinearProgressIndicator(
                          value: medal.progress / medal.target,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.earned
                              ? 'کسب شده'
                              : '${gameNumber(medal.progress)} از ${gameNumber(medal.target)}',
                          textAlign: TextAlign.center,
                          style: gameMuted(context),
                        ),
                      ] else
                        Text(
                          item.earned ? 'کسب شده' : 'در مسیر',
                          textAlign: TextAlign.center,
                          style: gameMuted(context),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: widget.onLearn,
          child: const Text('ادامه یادگیری'),
        ),
        const SizedBox(height: 8),
        Text(
          'نشان‌ها از فعالیت تأییدشده حساب دریافت می‌شوند؛ دریافت تکراری پاداش وجود ندارد.',
          style: gameMuted(context),
        ),
      ],
    );
  }
}
