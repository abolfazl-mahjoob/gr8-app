import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../domain/rewards.dart';

class RewardsPanel extends StatelessWidget {
  const RewardsPanel({required this.summary, super.key});

  final RewardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final next = summary.nextLevelXp;
    final earned = summary.achievements.where((a) => a.earned).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Gr8Icon(Gr8Glyph.trophy, size: 32, color: colors.primary),
                const SizedBox(height: 12),
                Text(
                  'سطح ${summary.level} · ${summary.levelTitle}',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  '${summary.xp} XP',
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.primary,
                  ),
                ),
                if (next != null) ...[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(value: summary.xp / next),
                  const SizedBox(height: 8),
                  Text('امتیاز تا سطح بعد: ${next - summary.xp}'),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'دستاوردها · $earned از ${summary.achievements.length}',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (summary.achievements.isEmpty)
          const Text('هنوز دستاوردی برای نمایش وجود ندارد.'),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width >= 800 ? 3 : (width >= 490 ? 2 : 1);
            final itemWidth = (width - (columns - 1) * 12) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final item in summary.achievements)
                  SizedBox(
                    width: itemWidth,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Gr8Icon(
                              item.earned ? Gr8Glyph.trophy : Gr8Glyph.lock,
                              size: 28,
                              color: item.earned
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              item.title,
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(item.description),
                            const SizedBox(height: 6),
                            Text(item.earned ? 'به‌دست آمده' : 'قفل‌شده'),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
