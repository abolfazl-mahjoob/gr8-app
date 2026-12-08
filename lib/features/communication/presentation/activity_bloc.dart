import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/domain/identity.dart';
import '../../gamification/domain/game_validation.dart';
import '../../settings/domain/learner_preferences.dart';
import '../domain/activity.dart';

enum ActivityStage { loading, ready, blocked }

final class ActivityState {
  const ActivityState(
    this.stage, {
    this.snapshot,
    this.busy = false,
    this.pending = false,
    this.problem,
  });

  final ActivityStage stage;
  final ActivitySnapshot? snapshot;
  final bool busy;
  final bool pending;
  final ActivityProblem? problem;
}

final class ActivityBloc extends Cubit<ActivityState> {
  ActivityBloc(this.access, this.currentIdentity, {this.identityChanges})
    : super(const ActivityState(ActivityStage.loading));

  final ActivityAccess access;
  final SessionIdentity? Function() currentIdentity;
  final Stream<void>? identityChanges;
  ActivitySession? _source;
  SessionIdentity? _binding;
  StreamSubscription<void>? _invalidations;
  StreamSubscription<ActivitySnapshot>? _changes;
  StreamSubscription<void>? _identityChanges;
  ActivitySnapshot? _deferred;
  ActivityCommand? _pending;
  bool _terminal = false;
  bool _started = false;
  bool _busy = false;
  int _revision = -1;
  Timer? _expiry;
  DateTime? _expiresAt;

  bool get _valid => !_terminal && !isClosed;

  bool _same(SessionIdentity value) {
    final active = currentIdentity();
    return active != null &&
        active.sameSession(value) &&
        active.expiresAt.isAfter(DateTime.now()) &&
        value.expiresAt.isAfter(DateTime.now());
  }

  bool _admitted() {
    final binding = _binding;
    if (!_valid) return false;
    final source = _source;
    if (binding != null &&
        _same(binding) &&
        (source == null || _same(source.binding))) {
      return true;
    }
    block(ActivityProblem.denied);
    return false;
  }

  Future<void> start() async {
    if (_started || !_valid) return;
    _started = true;
    final identity = currentIdentity();
    if (identity == null || !_same(identity)) {
      block(ActivityProblem.denied);
      return;
    }
    _binding = identity;
    _identityChanges = identityChanges?.listen(
      (_) => _admitted(),
      onError: (Object _) => block(ActivityProblem.denied),
      onDone: () => block(ActivityProblem.denied),
    );
    try {
      final source = await access.authorize(identity);
      if (!_admitted()) {
        unawaited(_release(source));
        return;
      }
      _source = source;
      if (!identity.sameSession(source.binding) || !_same(source.binding)) {
        block(ActivityProblem.denied);
        return;
      }
      final expiry = source.binding.expiresAt.isBefore(identity.expiresAt)
          ? source.binding.expiresAt
          : identity.expiresAt;
      _limitExpiry(expiry);
      _invalidations = source.invalidations.listen(
        (_) => block(ActivityProblem.denied),
        onError: (Object _) => block(ActivityProblem.unavailable),
        onDone: () => block(ActivityProblem.unavailable),
      );
      _changes = source.changes.listen(
        _receive,
        onError: (Object _) => block(ActivityProblem.unavailable),
        onDone: () => block(ActivityProblem.unavailable),
      );
      await refresh();
    } on ActivityFailure catch (failure) {
      block(failure.problem);
    } catch (_) {
      block(ActivityProblem.unavailable);
    }
  }

  void _limitExpiry(DateTime expiry) {
    final current = _expiresAt;
    if (current != null && !expiry.isBefore(current)) return;
    _expiresAt = expiry;
    _expiry?.cancel();
    _expiry = Timer(
      expiry.difference(DateTime.now()),
      () => block(ActivityProblem.expired),
    );
  }

  bool _id(String value) =>
      value.isNotEmpty && value.length <= 160 && value.trim() == value;

  bool _text(String value, int limit) =>
      value.trim().isNotEmpty && value.length <= limit;

  bool _unique(Iterable<String> values) {
    final ids = <String>{};
    return values.every((id) => _id(id) && ids.add(id));
  }

  bool _validate(ActivitySnapshot value) {
    final rewards = value.rewards;
    final threads = value.conversations;
    final notices = value.notices;
    final recipients = value.recipients;
    return _binding!.sameSession(value.binding) &&
        _same(value.binding) &&
        value.revision >= _revision &&
        value.revision >= 0 &&
        (rewards == null ||
            (GameValidation.valid(rewards) &&
                rewards.xp >= 0 &&
                rewards.level >= 0 &&
                (rewards.streakDays ?? 0) >= 0 &&
                (rewards.gemBalance ?? 0) >= 0 &&
                (rewards.dailyGoalMinutes == null ||
                    (rewards.dailyGoalMinutes! > 0 &&
                        rewards.dailyGoalMinutes! <= 1440)) &&
                (rewards.dailyQuestBonusXp ?? 0) >= 0 &&
                (rewards.dailyQuests == null ||
                    (rewards.dailyQuests!.length <= 30 &&
                        _unique(rewards.dailyQuests!.map((q) => q.id)) &&
                        rewards.dailyQuests!.every(
                          (q) =>
                              _text(q.title, 160) &&
                              q.target > 0 &&
                              q.progress >= 0 &&
                              q.progress <= q.target,
                        ))) &&
                _text(rewards.levelTitle, 160) &&
                (rewards.nextLevelXp == null ||
                    rewards.nextLevelXp! > rewards.xp) &&
                rewards.achievements.length <= 200 &&
                _unique(rewards.achievements.map((a) => a.id)) &&
                rewards.achievements.every(
                  (a) => _text(a.title, 160) && _text(a.description, 1000),
                ))) &&
        (recipients == null ||
            (threads != null &&
                recipients.length <= 100 &&
                _unique(recipients.map((r) => r.id)) &&
                recipients.every((r) => _text(r.label, 160)))) &&
        (!value.moreConversations || threads != null) &&
        (!value.moreNotices || notices != null) &&
        (threads == null ||
            (threads.length <= 200 &&
                threads.fold<int>(0, (n, t) => n + t.recent.length) <= 2000 &&
                _unique(threads.map((t) => t.id)) &&
                threads.every(
                  (t) =>
                      _text(t.title, 160) &&
                      t.unread >= 0 &&
                      t.recent.length <= 200 &&
                      _unique(t.recent.map((m) => m.id)) &&
                      t.recent.every(
                        (m) => _text(m.author, 160) && _text(m.text, 4000),
                      ),
                ))) &&
        (notices == null ||
            (notices.length <= 300 &&
                _unique(notices.map((n) => n.id)) &&
                notices.every(
                  (n) => _text(n.title, 160) && _text(n.body, 4000),
                )));
  }

  void _receive(ActivitySnapshot value) {
    if (!_admitted()) return;
    if (!_binding!.sameSession(value.binding) || !_same(value.binding)) {
      block(ActivityProblem.invalid);
      return;
    }
    if (value.revision <= _revision) return;
    if (!_validate(value)) {
      block(ActivityProblem.invalid);
      return;
    }
    if (_busy || _pending != null) {
      if (_deferred == null || value.revision > _deferred!.revision) {
        _deferred = value;
      }
      return;
    }
    _accept(value);
  }

  void _drain() {
    if (!_valid || _busy || _pending != null) return;
    final value = _deferred;
    _deferred = null;
    if (value != null && value.revision > _revision) _accept(value);
  }

  void _accept(ActivitySnapshot value) {
    if (!_admitted()) return;
    if (!_validate(value)) {
      block(ActivityProblem.invalid);
      return;
    }
    _limitExpiry(value.binding.expiresAt);
    _revision = value.revision;
    emit(ActivityState(ActivityStage.ready, snapshot: value));
  }

  Future<void> refresh() async {
    final source = _source;
    if (!_admitted() || source == null || _busy || _pending != null) return;
    _busy = true;
    emit(const ActivityState(ActivityStage.loading));
    try {
      _accept(await source.read());
    } on ActivityFailure catch (failure) {
      block(failure.problem);
    } catch (_) {
      block(ActivityProblem.unavailable);
    } finally {
      _busy = false;
      _drain();
    }
  }

  Future<void> expand(ActivityWindow window, {String target = ''}) async {
    final source = _source;
    final value = state.snapshot;
    if (!_admitted() ||
        _busy ||
        _pending != null ||
        source == null ||
        value == null) {
      return;
    }
    final allowed = switch (window) {
      ActivityWindow.conversations =>
        value.moreConversations && (value.conversations?.length ?? 0) < 200,
      ActivityWindow.notices =>
        value.moreNotices && (value.notices?.length ?? 0) < 300,
      ActivityWindow.olderMessages =>
        value.conversations?.any(
              (t) => t.id == target && t.hasOlder && t.recent.length < 200,
            ) ??
            false,
    };
    if (!allowed) return;
    _busy = true;
    emit(ActivityState(ActivityStage.ready, snapshot: value, busy: true));
    try {
      final result = await source.expand((
        window: window,
        target: target,
        expectedRevision: value.revision,
      ));
      if (!_admitted()) return;
      if (!_validate(result) ||
          !_retainsWindow(value, result, window, target)) {
        block(ActivityProblem.invalid);
        return;
      }
      _accept(result);
    } on ActivityFailure catch (failure) {
      block(failure.problem);
    } catch (_) {
      block(ActivityProblem.unavailable);
    } finally {
      _busy = false;
      _drain();
    }
  }

  bool _retainsWindow(
    ActivitySnapshot previous,
    ActivitySnapshot next,
    ActivityWindow window,
    String target,
  ) {
    switch (window) {
      case ActivityWindow.conversations:
        final before = previous.conversations!;
        final after = next.conversations;
        return after != null &&
            (after.length > before.length || !next.moreConversations) &&
            before.every((t) => after.any((n) => n.id == t.id));
      case ActivityWindow.notices:
        final before = previous.notices!;
        final after = next.notices;
        return after != null &&
            (after.length > before.length || !next.moreNotices) &&
            before.every((n) => after.any((a) => a.id == n.id));
      case ActivityWindow.olderMessages:
        final before = previous.conversations!.firstWhere(
          (t) => t.id == target,
        );
        final matches = next.conversations?.where((t) => t.id == target);
        if (matches == null || matches.isEmpty) return false;
        final after = matches.single;
        return (after.recent.length > before.recent.length ||
                !after.hasOlder) &&
            before.recent.every((m) => after.recent.any((n) => n.id == m.id));
    }
  }

  String _newId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Future<bool> perform(
    ActivityAction action, {
    String target = '',
    String text = '',
    LearnerPreference? preference,
    bool? enabled,
    int? expectedCost,
    int? minuteOfDay,
    int? weekdayMask,
  }) async {
    final snapshot = state.snapshot;
    if (!_admitted() || _busy || _pending != null || snapshot == null) {
      return false;
    }
    final threads = snapshot.conversations;
    final rewards = snapshot.rewards;
    final game = rewards?.game;
    final shop = game?.shop;
    final league = game?.league;
    final friends = game?.friends;
    final reminder = game?.reminder;
    final balance = rewards?.gemBalance;
    final allowed = switch (action) {
      ActivityAction.send =>
        _text(text, 4000) &&
            (threads?.any((t) => t.id == target && t.canReply) ?? false),
      ActivityAction.startConversation =>
        _text(text, 4000) &&
            (snapshot.recipients?.any((r) => r.id == target) ?? false),
      ActivityAction.readConversation =>
        threads?.any((t) => t.id == target && t.unread > 0) ?? false,
      ActivityAction.readNotice =>
        snapshot.notices?.any((n) => n.id == target && !n.read) ?? false,
      ActivityAction.preference =>
        preference != null &&
            enabled != null &&
            (snapshot.preferences?.values.containsKey(preference) ?? false),
      ActivityAction.purchaseFrame =>
        shop != null &&
            shop.canPurchase &&
            expectedCost != null &&
            balance != null &&
            balance >= expectedCost &&
            shop.items.any(
              (i) => i.id == target && !i.owned && i.cost == expectedCost,
            ),
      ActivityAction.equipFrame =>
        shop != null &&
            shop.canEquip &&
            (target.isEmpty
                ? shop.equippedId != null
                : shop.equippedId != target &&
                      shop.items.any((i) => i.id == target && i.owned)),
      ActivityAction.leagueParticipation =>
        league != null &&
            league.canChangeParticipation &&
            enabled != null &&
            league.joined != enabled,
      ActivityAction.joinFriendGoal =>
        friends != null &&
            friends.canJoin &&
            friends.activeId == null &&
            friends.choices.any((g) => g.id == target),
      ActivityAction.leaveFriendGoal =>
        friends != null &&
            friends.canLeave &&
            friends.activeId != null &&
            friends.activeId == target,
      ActivityAction.reminderSchedule =>
        reminder != null &&
            reminder.canEdit &&
            GameValidation.validSchedule(minuteOfDay, weekdayMask),
      ActivityAction.dismissReminder =>
        reminder != null && reminder.canDismissToday,
    };
    if (!allowed) return false;
    _pending = (
      id: _newId(),
      expectedRevision: snapshot.revision,
      action: action,
      target: target,
      text: text,
      preference: preference,
      enabled: enabled,
      expectedCost: expectedCost,
      minuteOfDay: minuteOfDay,
      weekdayMask: weekdayMask,
    );
    await retry();
    return true;
  }

  Future<void> retry() async {
    final source = _source;
    final command = _pending;
    final snapshot = state.snapshot;
    if (!_admitted() ||
        _busy ||
        source == null ||
        command == null ||
        snapshot == null) {
      return;
    }
    _busy = true;
    emit(
      ActivityState(
        ActivityStage.ready,
        snapshot: snapshot,
        busy: true,
        pending: true,
      ),
    );
    try {
      final receipt = await source.perform(command);
      if (!_admitted()) return;
      if (receipt.commandId != command.id ||
          receipt.snapshot.revision <= command.expectedRevision) {
        block(ActivityProblem.invalid);
        return;
      }
      _pending = null;
      _accept(receipt.snapshot);
    } on ActivityFailure catch (failure) {
      if (!_admitted()) return;
      if (failure.problem == ActivityProblem.unavailable) {
        _uncertain(snapshot);
      } else {
        block(failure.problem);
      }
    } catch (_) {
      if (_admitted()) _uncertain(snapshot);
    } finally {
      _busy = false;
      _drain();
    }
  }

  void _uncertain(ActivitySnapshot snapshot) => emit(
    ActivityState(
      ActivityStage.ready,
      snapshot: snapshot,
      pending: true,
      problem: ActivityProblem.unavailable,
    ),
  );

  void block(ActivityProblem problem) {
    if (!_valid) return;
    _terminal = true;
    _expiry?.cancel();
    _pending = null;
    _deferred = null;
    final source = _source;
    _source = null;
    final invalidations = _invalidations;
    final changes = _changes;
    final identityChanges = _identityChanges;
    _identityChanges = null;
    _invalidations = null;
    _changes = null;
    emit(ActivityState(ActivityStage.blocked, problem: problem));
    if (invalidations != null) unawaited(_cancel(invalidations));
    if (changes != null) unawaited(_cancel(changes));
    if (identityChanges != null) unawaited(_cancel(identityChanges));
    if (source != null) unawaited(_release(source));
  }

  Future<void> _cancel<T>(StreamSubscription<T> subscription) async {
    try {
      await subscription.cancel();
    } catch (_) {
      // The local state has already been cleared.
    }
  }

  Future<void> _release(ActivitySession source) async {
    try {
      await source.close();
    } catch (_) {
      // The adapter must revoke access at entry even if teardown fails.
    }
  }

  @override
  Future<void> close() async {
    block(ActivityProblem.denied);
    await super.close();
  }
}
