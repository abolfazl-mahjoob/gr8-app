typedef Achievement = ({
  String id,
  String title,
  String description,
  bool earned,
});

/// Server-reported display state. Never computes or awards XP, levels or
/// achievement eligibility from local activity.
final class RewardSummary {
  RewardSummary({
    required this.xp,
    required this.level,
    required this.levelTitle,
    this.nextLevelXp,
    Iterable<Achievement> achievements = const [],
  }) : achievements = List.unmodifiable(achievements);

  final int xp;
  final int level;
  final String levelTitle;
  final int? nextLevelXp;
  final List<Achievement> achievements;
}
