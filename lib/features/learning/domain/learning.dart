import '../../library/domain/library.dart';
import '../../library/domain/library_validation.dart';

enum LearningProblem { denied, expired, unavailable, invalid, conflict, limit }

final class LearningFailure implements Exception {
  const LearningFailure(this.problem);
  final LearningProblem problem;
}

bool learningId(String value) =>
    value.isNotEmpty &&
    value.length <= 128 &&
    value.trim() == value &&
    !value.runes.any((rune) => rune < 32 || rune == 127);

Never invalidLearning() => throw const LearningFailure(LearningProblem.invalid);

/// Application projection only. The approved SDK derives identity from the
/// authenticated session; the client never supplies an identity claim.
typedef LearningBinding = ({String account, String device, CourseRef course});

final class LessonProgress {
  LessonProgress({
    required this.lesson,
    required this.revision,
    required this.resume,
    required this.completed,
  }) {
    if (!LibraryValidation.validLessonRef(lesson) ||
        revision < 0 ||
        resume.isNegative ||
        resume > const Duration(days: 7)) {
      invalidLearning();
    }
  }

  final LessonRef lesson;
  final int revision;
  final Duration resume;
  final bool completed;
}

enum CertificateStage { unavailable, eligible, issued, revoked }

final class CertificateView {
  CertificateView({
    required this.course,
    required this.stage,
    this.title,
    this.issuedAt,
    this.reference,
  }) {
    if (!LibraryValidation.validCourseRef(course) ||
        (stage == CertificateStage.issued &&
            (title == null ||
                title!.trim().isEmpty ||
                title!.length > 300 ||
                issuedAt == null ||
                reference == null ||
                !learningId(reference!))) ||
        (stage != CertificateStage.issued &&
            (title != null || issuedAt != null || reference != null))) {
      invalidLearning();
    }
  }

  final CourseRef course;
  final CertificateStage stage;
  final String? title;
  final DateTime? issuedAt;
  final String? reference;
}

final class LearningSnapshot {
  LearningSnapshot({
    required this.course,
    required this.percent,
    required this.requiredCount,
    required this.completedCount,
    required Iterable<LessonProgress> lessons,
    required this.certificate,
    this.next,
  }) : lessons = List.unmodifiable(lessons) {
    if (!LibraryValidation.validCourseRef(course) ||
        percent < 0 ||
        percent > 100 ||
        requiredCount < 0 ||
        requiredCount > 1000 ||
        completedCount < 0 ||
        completedCount > requiredCount ||
        this.lessons.length > 1000 ||
        this.lessons.map((item) => item.lesson).toSet().length !=
            this.lessons.length ||
        this.lessons.any((item) => item.lesson.course != course) ||
        certificate.course != course ||
        (next != null && next!.course != course)) {
      invalidLearning();
    }
  }

  final CourseRef course;
  final int percent;
  final int requiredCount;
  final int completedCount;
  final List<LessonProgress> lessons;
  final LessonRef? next;
  final CertificateView certificate;

  LessonProgress? progress(LessonRef lesson) {
    for (final item in lessons) {
      if (item.lesson == lesson) return item;
    }
    return null;
  }
}

/// Resume intent is never proof of consumption or completion.
final class ResumeIntent {
  ResumeIntent({
    required this.id,
    required this.lesson,
    required this.expectedRevision,
    required Duration position,
  }) : position = Duration(milliseconds: position.inMilliseconds) {
    if (!learningId(id) ||
        !LibraryValidation.validLessonRef(lesson) ||
        expectedRevision < 0 ||
        position.isNegative ||
        position > const Duration(days: 7)) {
      invalidLearning();
    }
  }

  final String id;
  final LessonRef lesson;
  final int expectedRevision;
  final Duration position;
}

enum ResumeOutcome { applied, conflict, denied, rejected }

final class ResumeReceipt {
  const ResumeReceipt(this.id, this.lesson, this.outcome);
  final String id;
  final LessonRef lesson;
  final ResumeOutcome outcome;
}

/// Account/device/course-scoped durable journal adapter. Put is atomic,
/// immutable per id and idempotent; remove is idempotent. Only resume intent
/// may be stored here, never questions, answers, grades or proof assertions.
/// A real adapter must enforce private storage and logout isolation.
abstract interface class ResumeJournal {
  Future<List<ResumeIntent>> pending(LearningBinding binding);
  Future<void> put(LearningBinding binding, ResumeIntent event);
  Future<void> remove(LearningBinding binding, String id);
}

abstract interface class LearningAccess {
  Future<AuthorizedLearning> authorize(CourseRef course);
}

abstract interface class AuthorizedLearning {
  LearningBinding get binding;
  DateTime get expiresAt;
  Stream<LearningProblem> get invalidations;
  ResumeJournal get journal;
  Future<LearningSnapshot> read();
  Future<ResumeReceipt> recordResume(ResumeIntent intent);
  Future<void> renew();
  Future<void> close();
}

/// Optional synthetic review actions. Only the offline demo implements this
/// capability; a real completion/note contract must use an approved SDK.
abstract interface class OfflineLessonReviewActions {
  Future<void> completeDemoLesson(LessonRef lesson);
  Future<void> saveDemoNote(
    LessonRef lesson, {
    required String title,
    required String text,
    required Duration? position,
  });
}
