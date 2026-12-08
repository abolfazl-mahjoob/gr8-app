import 'game_projection.dart';

typedef Achievement = ({
  String id,
  String title,
  String description,
  bool earned,
});

enum DailyQuestKind { practice, lesson, note }

typedef DailyQuest = ({
  String id,
  String title,
  DailyQuestKind kind,
  int progress,
  int target,
});

/// Server-reported display state. Never computes or awards XP, levels or
/// achievement eligibility from local activity.
final class RewardSummary {
  RewardSummary({
    required this.xp,
    required this.level,
    required this.levelTitle,
    this.nextLevelXp,
    this.streakDays,
    this.gemBalance,
    this.dailyGoalMinutes,
    this.dailyQuestBonusXp,
    this.game,
    Iterable<DailyQuest>? dailyQuests,
    Iterable<Achievement> achievements = const [],
  }) : achievements = List.unmodifiable(achievements),
       dailyQuests = dailyQuests == null
           ? null
           : List.unmodifiable(dailyQuests);

  final int xp;
  final int level;
  final String levelTitle;
  final int? nextLevelXp;
  final int? streakDays;
  final int? gemBalance;
  final int? dailyGoalMinutes;
  final int? dailyQuestBonusXp;
  final GameProjection? game;
  final List<DailyQuest>? dailyQuests;
  final List<Achievement> achievements;
}
