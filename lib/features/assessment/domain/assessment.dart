import '../../learning/domain/learning.dart';
import '../../library/domain/library.dart';
import '../../library/domain/library_validation.dart';

enum AssessmentMode { exercise, quiz, exam }

enum AttemptStage { started, submitted, graded, invalidated }

final class AnswerOption {
  AnswerOption(this.id, this.label) {
    if (!learningId(id) || label.trim().isEmpty || label.runes.length > 1000) {
      invalidLearning();
    }
  }
  final String id;
  final String label;
}

final class LearnerQuestion {
  LearnerQuestion({
    required this.id,
    required this.prompt,
    required this.points,
    Iterable<AnswerOption> options = const [],
  }) : options = List.unmodifiable(options) {
    if (!learningId(id) ||
        prompt.trim().isEmpty ||
        prompt.runes.length > 10000 ||
        points < 1 ||
        points > 1000 ||
        this.options.length == 1 ||
        this.options.length > 10 ||
        this.options.map((option) => option.id).toSet().length !=
            this.options.length) {
      invalidLearning();
    }
  }
  final String id;
  final String prompt;
  final int points;
  final List<AnswerOption> options;
}

/// Learner-only projection. No answer key, explanation, grading metadata or
/// client pass rule is present before submission.
final class AssessmentDefinition {
  AssessmentDefinition({
    required this.lesson,
    required this.mode,
    required this.duration,
    required this.maxAttempts,
    required Iterable<LearnerQuestion> questions,
  }) : questions = List.unmodifiable(questions) {
    if (!LibraryValidation.validLessonRef(lesson) ||
        duration.isNegative ||
        duration > const Duration(days: 1) ||
        maxAttempts < 1 ||
        maxAttempts > 100 ||
        this.questions.isEmpty ||
        this.questions.length > 100 ||
        this.questions.map((question) => question.id).toSet().length !=
            this.questions.length) {
      invalidLearning();
    }
  }
  final LessonRef lesson;
  final AssessmentMode mode;
  final Duration duration;
  final int maxAttempts;
  final List<LearnerQuestion> questions;
}

final class LearnerAnswer {
  LearnerAnswer(this.question, {this.option, this.text = ''}) {
    if (!learningId(question) ||
        (option != null && !learningId(option!)) ||
        text.runes.length > 10000 ||
        (option != null && text.isNotEmpty)) {
      invalidLearning();
    }
  }
  final String question;
  final String? option;
  final String text;
}

final class AssessmentResult {
  AssessmentResult({
    required this.earned,
    required this.possible,
    required this.passed,
  }) {
    if (possible < 1 || possible > 100000 || earned < 0 || earned > possible) {
      invalidLearning();
    }
  }
  final int earned;
  final int possible;
  final bool passed;
}

final class AttemptView {
  AttemptView({
    required this.lesson,
    required this.id,
    required this.number,
    required this.stage,
    required this.serverNow,
    this.deadline,
    this.result,
    Iterable<LearnerAnswer> answers = const [],
  }) : answers = List.unmodifiable(answers) {
    if (!LibraryValidation.validLessonRef(lesson) ||
        !learningId(id) ||
        number < 1 ||
        number > 100 ||
        (stage == AttemptStage.graded) != (result != null) ||
        this.answers.length > 100 ||
        this.answers.map((answer) => answer.question).toSet().length !=
            this.answers.length) {
      invalidLearning();
    }
  }

  final LessonRef lesson;
  final String id;
  final int number;
  final AttemptStage stage;
  final DateTime serverNow;
  final DateTime? deadline;
  final AssessmentResult? result;
  final List<LearnerAnswer> answers;
}

final class AssessmentOverview {
  AssessmentOverview({
    required this.lesson,
    required this.mode,
    required this.allocated,
    required this.maxAttempts,
    required this.duration,
    this.current,
  }) {
    if (!LibraryValidation.validLessonRef(lesson) ||
        maxAttempts < 1 ||
        maxAttempts > 100 ||
        allocated < 0 ||
        allocated > maxAttempts ||
        duration.isNegative ||
        duration > const Duration(days: 1) ||
        (current != null &&
            (current!.lesson != lesson || current!.number > allocated))) {
      invalidLearning();
    }
  }
  final LessonRef lesson;
  final AssessmentMode mode;
  final int allocated;
  final int maxAttempts;
  final Duration duration;
  final AttemptView? current;
}

final class AssessmentSession {
  const AssessmentSession(this.definition, this.attempt);
  final AssessmentDefinition definition;
  final AttemptView attempt;
}

/// The approved SDK owns authenticated enrollment and attempt scope. Start
/// uses a stable request id; submit retries the exact frozen answer payload.
/// Read restores a server-owned attempt, not a local timer or grade.
abstract interface class AssessmentAccess {
  Future<AuthorizedAssessment> authorize(LessonRef lesson);
}

abstract interface class AuthorizedAssessment {
  LessonRef get lesson;
  DateTime get expiresAt;
  Stream<LearningProblem> get invalidations;
  Future<AssessmentOverview> overview();
  Future<AssessmentSession> start(String requestId);
  Future<AssessmentSession> readAttempt(String id);
  Future<AttemptView> submit(String id, List<LearnerAnswer> answers);
  Future<void> renew();
  Future<void> close();
}
