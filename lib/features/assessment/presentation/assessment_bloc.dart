import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../learning/domain/learning.dart';
import '../../library/domain/library.dart';
import '../../library/domain/library_validation.dart';
import '../domain/assessment.dart';

enum AssessmentStage { loading, overview, active, finished, blocked }

final class AssessmentState {
  const AssessmentState(
    this.stage, {
    this.overview,
    this.definition,
    this.attempt,
    this.answers = const {},
    this.remaining,
    this.busy = false,
    this.frozen = false,
    this.problem,
  });

  final AssessmentStage stage;
  final AssessmentOverview? overview;
  final AssessmentDefinition? definition;
  final AttemptView? attempt;
  final Map<String, LearnerAnswer> answers;
  final Duration? remaining;
  final bool busy;
  final bool frozen;
  final LearningProblem? problem;
}

/// One authorized assessment session. The deadline display uses elapsed
/// monotonic time from a server observation, not the device's civil clock.
/// Only the server may accept a submission or return a final grade.
final class AssessmentBloc extends Cubit<AssessmentState> {
  AssessmentBloc(this._library, this._access, this._lesson)
    : super(const AssessmentState(AssessmentStage.loading));

  final LibrarySource _library;
  final AssessmentAccess _access;
  final LessonRef _lesson;
  AuthorizedAssessment? _source;
  AssessmentOverview? _overview;
  AssessmentDefinition? _definition;
  AttemptView? _attempt;
  final _answers = <String, LearnerAnswer>{};
  List<LearnerAnswer>? _frozen;
  String? _requestId;
  Timer? _timer;
  StreamSubscription<LearningProblem>? _invalidations;
  Future<void>? _release;
  bool _started = false;
  bool _terminal = false;
  bool _busy = false;
  bool _renewing = false;
  final _clock = Stopwatch();
  Duration? _timeBudget;

  bool get _valid =>
      !_terminal &&
      _source != null &&
      DateTime.now().isBefore(_source!.expiresAt);

  Duration? get _remaining {
    final budget = _timeBudget;
    if (budget == null) return null;
    final value = budget - _clock.elapsed;
    return value.isNegative ? Duration.zero : value;
  }

  bool get _editable =>
      _valid &&
      !_busy &&
      _frozen == null &&
      _attempt?.stage == AttemptStage.started &&
      (_remaining == null || _remaining! > Duration.zero);

  Future<void> start() async {
    if (_terminal || _started) return;
    _started = true;
    try {
      final detail = LibraryValidation.lessonDetail(
        _lesson,
        await _library.readLesson(_lesson),
      );
      if (_terminal) return;
      if (detail.access != LibraryAccess.allowed ||
          detail.lesson?.kind != LessonKind.assessment) {
        throw LearningFailure(
          detail.access == LibraryAccess.expired
              ? LearningProblem.expired
              : LearningProblem.denied,
        );
      }
      final source = await _access.authorize(_lesson);
      if (_terminal) {
        await source.close();
        return;
      }
      _source = source;
      if (!_valid || source.lesson != _lesson) {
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
      await refresh();
    } on LearningFailure catch (failure) {
      await block(failure.problem);
    } on LibraryFailure catch (failure) {
      await block(switch (failure.kind) {
        LibraryError.denied => LearningProblem.denied,
        LibraryError.expired => LearningProblem.expired,
        _ => LearningProblem.unavailable,
      });
    } catch (_) {
      await block(LearningProblem.unavailable);
    }
  }

  void _publish({LearningProblem? problem}) {
    if (!_valid || isClosed) return;
    final attempt = _attempt;
    emit(
      AssessmentState(
        _overview == null
            ? AssessmentStage.loading
            : attempt == null
            ? AssessmentStage.overview
            : attempt.stage == AttemptStage.started && _definition != null
            ? AssessmentStage.active
            : AssessmentStage.finished,
        overview: _overview,
        definition: attempt?.stage == AttemptStage.started ? _definition : null,
        attempt: attempt,
        answers: Map.unmodifiable(_answers),
        remaining: _remaining,
        busy: _busy,
        frozen: _frozen != null,
        problem: problem,
      ),
    );
  }

  Future<void> _tick() async {
    if (_terminal) return;
    if (!_valid) {
      await block(LearningProblem.expired);
      return;
    }
    if (_attempt?.stage == AttemptStage.started && _timeBudget != null) {
      _publish(problem: state.problem);
    }
    final source = _source!;
    if (_renewing ||
        source.expiresAt.difference(DateTime.now()) >
            const Duration(seconds: 60)) {
      return;
    }
    _renewing = true;
    final previous = source.expiresAt;
    try {
      await source.renew().timeout(const Duration(seconds: 15));
      if (!_terminal &&
          (!_valid ||
              !source.expiresAt.isAfter(previous) ||
              source.lesson != _lesson)) {
        await block(LearningProblem.expired);
      }
    } catch (_) {
      await block(LearningProblem.unavailable);
    } finally {
      _renewing = false;
    }
  }

  Future<void> _operation(
    Future<void> Function(AuthorizedAssessment) action,
  ) async {
    if (!_valid || _busy) return;
    _busy = true;
    _publish();
    LearningProblem? problem;
    try {
      await action(_source!);
    } on LearningFailure catch (failure) {
      if (failure.problem == LearningProblem.denied ||
          failure.problem == LearningProblem.invalid) {
        await block(failure.problem);
      } else {
        if (failure.problem == LearningProblem.limit) _requestId = null;
        problem = failure.problem;
      }
    } catch (_) {
      problem = LearningProblem.unavailable;
    } finally {
      _busy = false;
      _publish(problem: problem);
    }
  }

  Future<void> refresh() => _operation((source) async {
    // Resolve ambiguous allocation by replaying the exact request id, not
    // by silently allocating a second attempt.
    if (_requestId != null) {
      await _begin(source);
      return;
    }
    final overview = await source.overview().timeout(
      const Duration(seconds: 15),
    );
    if (!_valid) return;
    if (overview.lesson != _lesson) invalidLearning();
    final current = overview.current;
    _overview = overview;
    if (current == null) {
      if (_attempt != null) invalidLearning();
      return;
    }
    if (_attempt != null &&
        current.id != _attempt!.id &&
        _attempt!.stage == AttemptStage.started) {
      throw const LearningFailure(LearningProblem.conflict);
    }
    if (current.stage == AttemptStage.started) {
      final roundTrip = Stopwatch()..start();
      final session = await source
          .readAttempt(current.id)
          .timeout(const Duration(seconds: 15));
      if (!_valid) return;
      if (session.attempt.id != current.id) invalidLearning();
      _admit(session, roundTrip.elapsed);
    } else {
      _admitResult(current);
    }
  });

  String _id() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Future<void> begin() => _operation((source) async {
    final overview = _overview;
    if (overview == null ||
        _attempt?.stage == AttemptStage.started ||
        (_requestId == null && overview.allocated >= overview.maxAttempts)) {
      return;
    }
    _requestId ??= _id();
    await _begin(source);
  });

  Future<void> _begin(AuthorizedAssessment source) async {
    final request = _requestId!;
    final roundTrip = Stopwatch()..start();
    final session = await source
        .start(request)
        .timeout(const Duration(seconds: 15));
    if (!_valid) return;
    if (_attempt?.id != session.attempt.id &&
        _attempt?.stage == AttemptStage.started) {
      invalidLearning();
    }
    _admit(session, roundTrip.elapsed);
    _requestId = null;
  }

  bool _validAnswer(LearnerQuestion question, LearnerAnswer answer) {
    if (answer.question != question.id) return false;
    if (question.options.isEmpty) return answer.option == null;
    return answer.text.isEmpty &&
        (answer.option == null ||
            question.options.any((option) => option.id == answer.option));
  }

  void _admit(AssessmentSession session, Duration roundTrip) {
    final definition = session.definition;
    final attempt = session.attempt;
    final overview = _overview;
    if (overview == null ||
        definition.lesson != _lesson ||
        attempt.lesson != _lesson ||
        definition.mode != overview.mode ||
        definition.duration != overview.duration ||
        definition.maxAttempts != overview.maxAttempts ||
        attempt.number > definition.maxAttempts ||
        (definition.duration == Duration.zero) != (attempt.deadline == null)) {
      invalidLearning();
    }
    final byId = {
      for (final question in definition.questions) question.id: question,
    };
    if (attempt.answers.any((answer) {
      final question = byId[answer.question];
      return question == null || !_validAnswer(question, answer);
    })) {
      invalidLearning();
    }
    final same = _attempt?.id == attempt.id;
    if (same &&
        _attempt!.stage != AttemptStage.started &&
        attempt.stage == AttemptStage.started) {
      invalidLearning();
    }
    if (same && _attempt!.deadline != attempt.deadline) invalidLearning();
    if (attempt.stage != AttemptStage.started) {
      _admitResult(attempt);
      return;
    }
    final deadline = attempt.deadline;
    Duration? nextBudget;
    if (deadline != null) {
      final remaining = deadline.difference(attempt.serverNow) - roundTrip;
      if (remaining > definition.duration) invalidLearning();
      nextBudget = remaining.isNegative ? Duration.zero : remaining;
      // A refreshed server observation must not extend an existing timer.
      final previous = same ? _remaining : null;
      if (previous != null && previous < nextBudget) nextBudget = previous;
    }
    if (!same) {
      _answers
        ..clear()
        ..addEntries(
          attempt.answers.map((answer) => MapEntry(answer.question, answer)),
        );
      _frozen = null;
    } else if (_definition != null) {
      final old = _definition!;
      if (old.questions.length != definition.questions.length) {
        invalidLearning();
      }
      for (var i = 0; i < old.questions.length; i++) {
        final a = old.questions[i];
        final b = definition.questions[i];
        if (a.id != b.id ||
            a.prompt != b.prompt ||
            a.points != b.points ||
            a.options.length != b.options.length) {
          invalidLearning();
        }
        for (var j = 0; j < a.options.length; j++) {
          if (a.options[j].id != b.options[j].id ||
              a.options[j].label != b.options[j].label) {
            invalidLearning();
          }
        }
      }
    }
    _definition = definition;
    _attempt = attempt;
    _timeBudget = nextBudget;
    _clock
      ..reset()
      ..start();
    _overview = AssessmentOverview(
      lesson: _lesson,
      mode: overview.mode,
      allocated: max(overview.allocated, attempt.number),
      maxAttempts: overview.maxAttempts,
      duration: overview.duration,
      current: attempt,
    );
  }

  void _admitResult(AttemptView result) {
    final overview = _overview;
    if (overview == null ||
        result.lesson != _lesson ||
        result.stage == AttemptStage.started ||
        result.number > overview.maxAttempts ||
        (_attempt?.id == result.id &&
            _attempt!.stage == AttemptStage.graded &&
            result.stage == AttemptStage.submitted)) {
      invalidLearning();
    }
    _attempt = result;
    _definition = null;
    _answers.clear();
    _frozen = null;
    _timeBudget = null;
    _clock.stop();
    _overview = AssessmentOverview(
      lesson: _lesson,
      mode: overview.mode,
      allocated: max(overview.allocated, result.number),
      maxAttempts: overview.maxAttempts,
      duration: overview.duration,
      current: result,
    );
  }

  void answer(LearnerAnswer value) {
    if (!_editable || _definition == null) return;
    final found = _definition!.questions.where(
      (question) => question.id == value.question,
    );
    if (found.isEmpty || !_validAnswer(found.single, value)) return;
    _answers[value.question] = value;
    _publish();
  }

  Future<void> submit() => _operation((source) async {
    final attempt = _attempt;
    final definition = _definition;
    if (attempt == null ||
        definition == null ||
        attempt.stage != AttemptStage.started) {
      return;
    }
    if (_frozen == null && _remaining != null && _remaining! <= Duration.zero) {
      throw const LearningFailure(LearningProblem.expired);
    }
    // A timeout may mean the server committed. Keep the exact payload
    // immutable and allow that retry even after the displayed deadline.
    _frozen ??= List.unmodifiable([
      for (final question in definition.questions) ?_answers[question.id],
    ]);
    final result = await source
        .submit(attempt.id, _frozen!)
        .timeout(const Duration(seconds: 15));
    if (!_valid) return;
    if (result.id != attempt.id ||
        result.number != attempt.number ||
        result.deadline != attempt.deadline ||
        result.stage == AttemptStage.started) {
      invalidLearning();
    }
    final grade = result.result;
    if (grade != null &&
        grade.possible !=
            definition.questions.fold<int>(
              0,
              (total, question) => total + question.points,
            )) {
      invalidLearning();
    }
    _admitResult(result);
  });

  Future<void> block(LearningProblem problem) {
    if (!_terminal) {
      _terminal = true;
      _timer?.cancel();
      _answers.clear();
      _frozen = null;
      _requestId = null;
      _overview = null;
      _definition = null;
      _attempt = null;
      _timeBudget = null;
      _clock.stop();
      if (!isClosed) {
        emit(AssessmentState(AssessmentStage.blocked, problem: problem));
      }
    }
    return _release ??= _disposeSource();
  }

  Future<void> _disposeSource() async {
    final source = _source;
    final subscription = _invalidations;
    _source = null;
    _invalidations = null;
    try {
      await Future.wait<void>([
        if (subscription != null) Future<void>.sync(subscription.cancel),
        if (source != null) Future<void>.sync(source.close),
      ]);
    } catch (_) {
      // The visible state has already been cleared.
    }
  }

  @override
  Future<void> close() async {
    await block(LearningProblem.unavailable);
    await super.close();
  }
}
