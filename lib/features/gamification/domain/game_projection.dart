/// Optional server-owned application values, not an HTTP contract.
enum GameTone { mint, lilac, peach, butter }

typedef MedalProgress = ({
  String achievementId,
  int progress,
  int target,
  GameTone tone,
});
typedef CalendarDay = ({String date, bool active, bool today});
typedef FrameReward = ({
  String id,
  String title,
  String description,
  GameTone tone,
  int cost,
  bool owned,
});
typedef LeagueEntry = ({
  String id,
  String label,
  int rank,
  int xp,
  bool self,
});
typedef FriendGoal = ({
  String id,
  String title,
  String description,
  String companionLabel,
  int target,
});

final class RewardCalendar {
  RewardCalendar({required Iterable<CalendarDay> days, required this.bestStreak})
    : days = List.unmodifiable(days);

  final List<CalendarDay> days;
  final int bestStreak;
}

final class FrameShop {
  FrameShop({
    required Iterable<FrameReward> items,
    required this.canPurchase,
    required this.canEquip,
    this.equippedId,
  }) : items = List.unmodifiable(items);

  final List<FrameReward> items;
  final bool canPurchase;
  final bool canEquip;
  final String? equippedId;
}

final class WeeklyLeague {
  WeeklyLeague({
    required this.title,
    required this.periodLabel,
    required this.joined,
    required this.canChangeParticipation,
    Iterable<LeagueEntry> entries = const [],
    this.weekXp,
  }) : entries = List.unmodifiable(entries);

  final String title;
  final String periodLabel;
  final bool joined;
  final bool canChangeParticipation;
  final List<LeagueEntry> entries;
  final int? weekXp;
}

final class FriendGoals {
  FriendGoals({
    required Iterable<FriendGoal> choices,
    required this.canJoin,
    required this.canLeave,
    this.activeId,
    this.ownProgress,
    this.peerProgress,
    this.periodLabel,
  }) : choices = List.unmodifiable(choices);

  final List<FriendGoal> choices;
  final bool canJoin;
  final bool canLeave;
  final String? activeId;
  final int? ownProgress;
  final int? peerProgress;
  final String? periodLabel;
}

/// Local wall-clock preference acknowledged by the server, not a local
/// notification permission or background delivery guarantee. Saturday is bit 0.
final class ReminderPlan {
  const ReminderPlan({
    required this.minuteOfDay,
    required this.weekdayMask,
    required this.canEdit,
    this.canDismissToday = false,
    this.suggestionTitle,
    this.suggestionBody,
  });

  final int minuteOfDay;
  final int weekdayMask;
  final bool canEdit;
  final bool canDismissToday;
  final String? suggestionTitle;
  final String? suggestionBody;
}

final class GameProjection {
  GameProjection({
    Iterable<MedalProgress> medals = const [],
    this.calendar,
    this.shop,
    this.league,
    this.friends,
    this.reminder,
    this.levelProgressPercent,
  }) : medals = List.unmodifiable(medals);

  final List<MedalProgress> medals;
  final RewardCalendar? calendar;
  final FrameShop? shop;
  final WeeklyLeague? league;
  final FriendGoals? friends;
  final ReminderPlan? reminder;
  final int? levelProgressPercent;
}
