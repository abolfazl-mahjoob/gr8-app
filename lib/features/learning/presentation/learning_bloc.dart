import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../library/domain/library.dart';
import '../domain/learning.dart';

enum LearningStage { loading, ready, blocked }

final class LearningState {
  const LearningState(
    this.stage, {
    this.snapshot,
    this.syncing = false,
    this.pending = false,
    this.conflicts = const {},
    this.suspended = const {},
    this.problem,
  });

  final LearningStage stage;
  final LearningSnapshot? snapshot;
  final bool syncing;
  final bool pending;
  final Set<LessonRef> conflicts;
  final Set<LessonRef> suspended;
  final LearningProblem? problem;
}

/// A route-scoped course session. Capture position as convenience only.
/// Never manufacture verified coverage, completion, eligibility or grades.
final class LearningBloc extends Cubit<LearningState> {
  LearningBloc(this._access, this._course, Iterable<LibraryLesson> lessons)
    : _lessons = {
        for (final lesson in lessons)
          if (lesson.access == LibraryAccess.allowed) lesson.ref: lesson,
      },
      super(const LearningState(LearningStage.loading));

  final LearningAccess _access;
  final CourseRef _course;
  final Map<LessonRef, LibraryLesson> _lessons;
  final _latest = <LessonRef, ({Duration position, int revision})>{};
  final _reserved = <LessonRef>{};
  final _staged = <LessonRef, ResumeIntent>{};
  final _conflicts = <LessonRef>{};
  final _suspended = <LessonRef>{};
  AuthorizedLearning? _session;
  LearningBinding? _binding;
  LearningSnapshot? _snapshot;
  StreamSubscription<LearningProblem>? _invalidations;
  Timer? _timer;
  bool _started = false;
  bool _terminal = false;
  bool _busy = false;
  bool _renewing = false;
  bool _reviewing = false;
  bool _pending = false;
  Future<void>? _release;
  final _clock = Stopwatch()..start();
  Duration _lastSync = Duration.zero;

  bool get _valid =>
      !_terminal &&
      _session != null &&
      DateTime.now().isBefore(_session!.expiresAt);

  Future<void> start() async {
    if (_started || _terminal) return;
    _started = true;
    try {
      final source = await _access.authorize(_course);
      if (_terminal) {
        await source.close();
        return;
      }
      _session = source;
      _binding = source.binding;
      if (!_valid ||
          source.binding.course != _course ||
          !learningId(source.binding.account) ||
          !learningId(source.binding.device)) {
        throw const LearningFailure(LearningProblem.denied);
      }
      _invalidations = source.invalidations.listen(
        (problem) => unawaited(block(problem)),
        onError: (Object _) => unawaited(block(LearningProblem.unavailable)),
        onDone: () => unawaited(block(LearningProblem.unavailable)),
      );
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => unawaited(_tick()),
      );
      await _refresh();
      if (_valid) await sync();
    } on LearningFailure catch (failure) {
      await block(failure.problem);
    } catch (_) {
      await block(LearningProblem.unavailable);
    }
  }

  void _publish({LearningProblem? problem}) {
    if (!_valid || isClosed) return;
    emit(
      LearningState(
        _snapshot == null ? LearningStage.loading : LearningStage.ready,
        snapshot: _snapshot,
        syncing: _busy || _reviewing,
        pending: _pending || _latest.isNotEmpty || _staged.isNotEmpty,
        conflicts: Set.unmodifiable(_conflicts),
        suspended: Set.unmodifiable(_suspended),
        problem: problem,
      ),
    );
  }

  bool _timed(LessonRef lesson) {
    final item = _lessons[lesson];
    return item != null &&
        (item.kind == LessonKind.video || item.kind == LessonKind.audio);
  }

  Future<void> _refresh() async {
    final source = _session!;
    final result = await source.read().timeout(const Duration(seconds: 15));
    if (!_valid) return;
    if (result.course != _course ||
        result.lessons.any(
          (progress) =>
              !_lessons.containsKey(progress.lesson) ||
              (_lessons[progress.lesson]!.durationSeconds != null &&
                  progress.resume >
                      Duration(
                        seconds: _lessons[progress.lesson]!.durationSeconds!,
                      )),
        ) ||
        (result.next != null && !_lessons.containsKey(result.next))) {
      invalidLearning();
    }
    _snapshot = result;
    _publish();
  }

  void observe(LessonRef lesson, Duration position) {
    if (!_valid ||
        _snapshot == null ||
        !_timed(lesson) ||
        _conflicts.contains(lesson) ||
        _suspended.contains(lesson) ||
        _reserved.contains(lesson) ||
        position.isNegative) {
      return;
    }
    final seconds = _lessons[lesson]!.durationSeconds;
    if (seconds == null ||
        seconds <= 0 ||
        position > Duration(seconds: seconds)) {
      return;
    }
    final previous =
        _latest[lesson]?.position ?? _snapshot!.progress(lesson)?.resume;
    if (previous != null &&
        (previous - position).abs() < const Duration(seconds: 2)) {
      return;
    }
    _latest[lesson] = (
      position: position,
      revision:
          _latest[lesson]?.revision ??
          _snapshot!.progress(lesson)?.revision ??
          0,
    );
  }

  Future<void> _tick() async {
    if (_terminal) return;
    if (!_valid) {
      await block(LearningProblem.expired);
      return;
    }
    final source = _session!;
    if (!_renewing &&
        source.expiresAt.difference(DateTime.now()) <=
            const Duration(seconds: 60)) {
      _renewing = true;
      final previous = source.expiresAt;
      try {
        await source.renew().timeout(const Duration(seconds: 15));
        if (!_terminal &&
            (!_valid ||
                !source.expiresAt.isAfter(previous) ||
                source.binding != _binding)) {
          await block(LearningProblem.expired);
        }
      } catch (_) {
        await block(LearningProblem.unavailable);
      } finally {
        _renewing = false;
      }
    }
    if (_valid && _clock.elapsed - _lastSync >= const Duration(seconds: 20)) {
      if (_latest.isNotEmpty || _pending || _staged.isNotEmpty) await sync();
    }
  }

  String _id() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Future<void> sync() async {
    if (!_valid || _busy || _reviewing || _snapshot == null) return;
    _busy = true;
    _lastSync = _clock.elapsed;
    _publish();
    LearningProblem? problem;
    final source = _session!;
    final binding = _binding!;
    try {
      final pending = await source.journal
          .pending(binding)
          .timeout(const Duration(seconds: 10));
      if (!_valid) return;
      if (pending.length > 100 ||
          pending.map((event) => event.id).toSet().length != pending.length ||
          pending.any((event) => event.lesson.course != _course)) {
        invalidLearning();
      }
      final events = [...pending];
      _reserved.addAll(pending.map((event) => event.lesson));
      for (final event in _staged.values.toList()) {
        if (!_valid) return;
        final matching = events.where((value) => value.id == event.id);
        if (matching.isNotEmpty) {
          final stored = matching.single;
          if (stored.lesson != event.lesson ||
              stored.expectedRevision != event.expectedRevision ||
              stored.position != event.position) {
            invalidLearning();
          }
        } else {
          if (events.length >= 100) break;
          await source.journal
              .put(binding, event)
              .timeout(const Duration(seconds: 10));
          if (!_valid) return;
          events.add(event);
        }
        _staged.remove(event.lesson);
      }
      for (final entry in _latest.entries.toList()) {
        if (!_valid) return;
        if (events.length >= 100 ||
            _reserved.contains(entry.key) ||
            _conflicts.contains(entry.key)) {
          continue;
        }
        final event = ResumeIntent(
          id: _id(),
          lesson: entry.key,
          expectedRevision: entry.value.revision,
          position: entry.value.position,
        );
        _reserved.add(entry.key);
        _latest.remove(entry.key);
        _staged[entry.key] = event;
        await source.journal
            .put(binding, event)
            .timeout(const Duration(seconds: 10));
        if (!_valid) return;
        _staged.remove(entry.key);
        events.add(event);
      }
      _pending = events.isNotEmpty;
      for (final event in events) {
        if (!_valid) return;
        if (!_timed(event.lesson)) {
          await source.journal
              .remove(binding, event.id)
              .timeout(const Duration(seconds: 10));
          continue;
        }
        final receipt = await source
            .recordResume(event)
            .timeout(const Duration(seconds: 15));
        if (!_valid) return;
        if (receipt.id != event.id || receipt.lesson != event.lesson) {
          invalidLearning();
        }
        if (receipt.outcome != ResumeOutcome.applied) {
          _conflicts.add(event.lesson);
          _latest.remove(event.lesson);
        }
        await source.journal
            .remove(binding, event.id)
            .timeout(const Duration(seconds: 10));
      }
      _pending = false;
      await _refresh();
      _reserved
        ..clear()
        ..addAll(_staged.keys);
    } on LearningFailure catch (failure) {
      if (failure.problem == LearningProblem.denied ||
          failure.problem == LearningProblem.expired ||
          failure.problem == LearningProblem.invalid) {
        await block(failure.problem);
      } else {
        _pending = true;
        problem = failure.problem;
      }
    } catch (_) {
      _pending = true;
      problem = LearningProblem.unavailable;
    } finally {
      _busy = false;
      _publish(problem: problem);
    }
  }

  bool get canReviewDemo =>
      _valid && _snapshot != null && _session is OfflineLessonReviewActions;

  bool canCompleteDemo(LessonRef lesson) =>
      canReviewDemo &&
      _lessons.containsKey(lesson) &&
      _lessons[lesson]!.kind != LessonKind.assessment &&
      _lessons[lesson]!.kind != LessonKind.live;

  Future<bool> completeDemoLesson(LessonRef lesson) async {
    if (!canCompleteDemo(lesson)) return false;
    return _review(lesson, (actions) => actions.completeDemoLesson(lesson));
  }

  Duration _lessonDuration(LessonRef lesson) =>
      Duration(seconds: _lessons[lesson]?.durationSeconds ?? 0);

  Future<bool> saveDemoNote(
    LessonRef lesson, {
    required String title,
    required String text,
    required Duration? position,
  }) async {
    if (title.length > 200 ||
        text.trim().isEmpty ||
        text.length > 4000 ||
        (position != null &&
            (!_timed(lesson) ||
                position.isNegative ||
                position > _lessonDuration(lesson)))) {
      return false;
    }
    return _review(
      lesson,
      (actions) => actions.saveDemoNote(
        lesson,
        title: title.trim(),
        text: text.trim(),
        position: position,
      ),
    );
  }

  Future<bool> _review(
    LessonRef lesson,
    Future<void> Function(OfflineLessonReviewActions actions) action,
  ) async {
    final source = _session;
    if (!canReviewDemo || !_lessons.containsKey(lesson)) return false;
    if (_busy || _reviewing) {
      return false;
    }
    if (source case final OfflineLessonReviewActions actions) {
      _reviewing = true;
      _publish();
      try {
        await action(actions).timeout(const Duration(seconds: 15));
        if (!_valid) return false;
        await _refresh();
        return _valid;
      } on LearningFailure catch (failure) {
        if (failure.problem == LearningProblem.denied ||
            failure.problem == LearningProblem.expired ||
            failure.problem == LearningProblem.invalid) {
          await block(failure.problem);
        }
        return false;
      } catch (_) {
        return false;
      } finally {
        _reviewing = false;
        _publish();
      }
    }
    return false;
  }

  /// Explicitly accept the server position. Never silently rebase a stale
  /// offline event or overwrite a newer device's resume point.
  void acknowledgeConflict(LessonRef lesson) {
    if (!_valid || _busy || state.problem != null) return;
    if (!_conflicts.remove(lesson)) return;
    _suspended.add(lesson);
    _latest.remove(lesson);
    _publish();
  }

  /// Only a new lesson selection may resume sampling after acknowledgement.
  /// The old player cannot overwrite the accepted server position.
  void reopenLesson(LessonRef lesson) {
    if (!_valid || _conflicts.contains(lesson)) return;
    if (_suspended.remove(lesson)) _publish();
  }

  Future<void> block(LearningProblem problem) {
    if (!_terminal) {
      _terminal = true;
      _timer?.cancel();
      _latest.clear();
      _reserved.clear();
      _staged.clear();
      _conflicts.clear();
      _suspended.clear();
      _snapshot = null;
      if (!isClosed) {
        emit(LearningState(LearningStage.blocked, problem: problem));
      }
    }
    return _release ??= _disposeSource();
  }

  Future<void> _disposeSource() async {
    final source = _session;
    final subscription = _invalidations;
    _session = null;
    _invalidations = null;
    try {
      await Future.wait<void>([
        if (subscription != null) Future<void>.sync(subscription.cancel),
        if (source != null) Future<void>.sync(source.close),
      ]);
    } catch (_) {
      // State has already been cleared.
    }
  }

  @override
  Future<void> close() async {
    await block(LearningProblem.unavailable);
    await super.close();
  }
}
