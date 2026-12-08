import 'rewards.dart';

abstract final class GameValidation {
  static bool _text(String value, int max) =>
      value.trim().isNotEmpty && value.length <= max;

  static bool _unique(Iterable<String> values) {
    final ids = <String>{};
    return values.every(
      (id) => _text(id, 160) && id.trim() == id && ids.add(id),
    );
  }

  static bool validSchedule(int? minute, int? mask) =>
      minute != null &&
      minute >= 0 &&
      minute < 1440 &&
      minute % 30 == 0 &&
      mask != null &&
      mask >= 0 &&
      mask <= 127;

  static bool _date(String value) {
    final date = DateTime.tryParse(value);
    return date != null &&
        value.length == 10 &&
        date.toIso8601String().substring(0, 10) == value;
  }

  static bool valid(RewardSummary rewards) {
    final game = rewards.game;
    if (game == null) return true;
    final percent = game.levelProgressPercent;
    if (percent != null && (percent < 0 || percent > 100)) return false;
    final medals = game.medals;
    if (medals.length > 200 ||
        !_unique(medals.map((m) => m.achievementId)) ||
        medals.any(
          (m) =>
              !rewards.achievements.any((a) => a.id == m.achievementId) ||
              m.target <= 0 ||
              m.progress < 0 ||
              m.progress > m.target,
        )) {
      return false;
    }
    final calendar = game.calendar;
    if (calendar != null) {
      final days = calendar.days;
      if (calendar.bestStreak < (rewards.streakDays ?? 0) ||
          days.isEmpty ||
          days.length > 28 ||
          !_unique(days.map((d) => d.date)) ||
          days.any((d) => !_date(d.date)) ||
          days.where((d) => d.today).length != 1 ||
          !days.last.today) {
        return false;
      }
      for (var i = 1; i < days.length; i++) {
        final previous = DateTime.parse('${days[i - 1].date}T00:00:00Z');
        final current = DateTime.parse('${days[i].date}T00:00:00Z');
        if (current.difference(previous).inDays != 1) return false;
      }
    }
    final shop = game.shop;
    if (shop != null &&
        (rewards.gemBalance == null ||
            shop.items.length > 100 ||
            !_unique(shop.items.map((i) => i.id)) ||
            shop.items.any(
              (i) =>
                  !_text(i.title, 160) ||
                  !_text(i.description, 1000) ||
                  i.cost < 0,
            ) ||
            (shop.equippedId != null &&
                !shop.items.any((i) => i.id == shop.equippedId && i.owned)))) {
      return false;
    }
    final league = game.league;
    if (league != null &&
        (!_text(league.title, 160) ||
            !_text(league.periodLabel, 160) ||
            league.entries.length > 100 ||
            !_unique(league.entries.map((e) => e.id)) ||
            league.entries.any(
              (e) => !_text(e.label, 160) || e.rank <= 0 || e.xp < 0,
            ) ||
            league.entries.map((e) => e.rank).toSet().length !=
                league.entries.length ||
            (league.joined
                ? league.entries.where((e) => e.self).length != 1 ||
                      league.weekXp == null ||
                      league.weekXp! < 0
                : league.entries.isNotEmpty || league.weekXp != null))) {
      return false;
    }
    final friends = game.friends;
    if (friends != null) {
      if (friends.choices.length > 30 ||
          !_unique(friends.choices.map((g) => g.id)) ||
          friends.choices.any(
            (g) =>
                !_text(g.title, 160) ||
                !_text(g.description, 1000) ||
                !_text(g.companionLabel, 160) ||
                g.target <= 0,
          )) {
        return false;
      }
      final active = friends.choices.where((g) => g.id == friends.activeId);
      final own = friends.ownProgress;
      final peer = friends.peerProgress;
      if (friends.activeId == null) {
        if (own != null || peer != null || friends.canLeave) return false;
      } else if (active.length != 1 ||
          own == null ||
          peer == null ||
          own < 0 ||
          peer < 0 ||
          own > active.single.target ||
          peer > active.single.target ||
          friends.periodLabel == null ||
          !_text(friends.periodLabel!, 160)) {
        return false;
      }
    }
    final reminder = game.reminder;
    if (reminder != null &&
        (!validSchedule(reminder.minuteOfDay, reminder.weekdayMask) ||
            (reminder.suggestionTitle == null) !=
                (reminder.suggestionBody == null) ||
            (reminder.suggestionTitle != null &&
                (!_text(reminder.suggestionTitle!, 160) ||
                    !_text(reminder.suggestionBody!, 1000))) ||
            (reminder.canDismissToday && reminder.suggestionTitle == null))) {
      return false;
    }
    return true;
  }
}
