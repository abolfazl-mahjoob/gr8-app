import 'dart:async';

import 'package:gr8_app/features/assessment/domain/assessment.dart';
import 'package:gr8_app/features/learning/domain/learning.dart';
import 'package:gr8_app/features/library/domain/library.dart';

const course = (courseId: 'learning-course', versionId: 'version-one');
const video = (course: course, lessonId: 'video-one');
const assessment = (course: course, lessonId: 'assessment-one');
const locked = (course: course, lessonId: 'locked-one');
const videoItem = LibraryLesson(
  ref: video,
  title: 'مبانی مدیریت محصول',
  kind: LessonKind.video,
  access: LibraryAccess.allowed,
  durationSeconds: 600,
);
const assessmentItem = LibraryLesson(
  ref: assessment,
  title: 'آزمون فصل اول',
  kind: LessonKind.assessment,
  access: LibraryAccess.allowed,
);
const lockedItem = LibraryLesson(
  ref: locked,
  title: 'آزمون نهایی',
  kind: LessonKind.assessment,
  access: LibraryAccess.denied,
);

final class LearningLibrary implements LibrarySource {
  bool denied = false;
  @override
  Future<LibraryCourseDetail> readCourse(CourseRef ref) async =>
      LibraryCourseDetail(
        course: LibraryCourse(
          ref: course,
          title: 'دوره مدیریت محصول',
          subtitle: 'تمرین و یادگیری',
          access: denied ? LibraryAccess.denied : LibraryAccess.allowed,
        ),
        sections: denied
            ? []
            : [
                LibrarySection(
                  id: 'chapter',
                  title: 'فصل اول',
                  lessons: const [videoItem, assessmentItem, lockedItem],
                ),
              ],
      );
  @override
  Future<LibraryLessonDetail> readLesson(LessonRef ref) async =>
      denied || ref == locked
      ? LibraryLessonDetail(ref: ref, access: LibraryAccess.denied)
      : LibraryLessonDetail(
          ref: ref,
          access: LibraryAccess.allowed,
          lesson: ref == video ? videoItem : assessmentItem,
        );
  @override
  Future<LibraryPageData> readLibrary(
    LibraryQuery query, {
    String? cursor,
  }) async => LibraryPageData(courses: [(await readCourse(course)).course]);
  @override
  Future<List<LibrarySubscription>> readSubscriptions() async => [];
}

/// Synthetic fixture only; this journal is deliberately not a production
/// persistent storage adapter.
final class FixtureJournal implements ResumeJournal {
  final entries = <LearningBinding, Map<String, ResumeIntent>>{};
  @override
  Future<List<ResumeIntent>> pending(LearningBinding binding) async =>
      List.of(entries[binding]?.values ?? const <ResumeIntent>[]);
  @override
  Future<void> put(LearningBinding binding, ResumeIntent event) async {
    (entries[binding] ??= {})[event.id] = event;
  }

  @override
  Future<void> remove(LearningBinding binding, String id) async {
    entries[binding]?.remove(id);
  }
}

final class FixtureLearning implements LearningAccess, AuthorizedLearning {
  @override
  final binding = (
    account: 'fixture-account',
    device: 'fixture-device',
    course: course,
  );
  @override
  final journal = FixtureJournal();
  @override
  DateTime expiresAt = DateTime.now().add(const Duration(minutes: 10));
  final events = StreamController<LearningProblem>.broadcast();
  final sent = <ResumeIntent>[];
  final receipts = <String, ResumeReceipt>{};
  int revision = 0;
  Duration position = Duration.zero;
  bool loseResponse = false;
  bool graded = false;
  bool closed = false;
  @override
  Stream<LearningProblem> get invalidations => events.stream;
  @override
  Future<AuthorizedLearning> authorize(CourseRef course) async => this;
  @override
  Future<LearningSnapshot> read() async => LearningSnapshot(
    course: course,
    percent: graded ? 50 : 0,
    requiredCount: 2,
    completedCount: graded ? 1 : 0,
    next: video,
    lessons: [
      LessonProgress(
        lesson: video,
        revision: revision,
        resume: position,
        completed: false,
      ),
      LessonProgress(
        lesson: assessment,
        revision: graded ? 1 : 0,
        resume: Duration.zero,
        completed: graded,
      ),
    ],
    certificate: CertificateView(
      course: course,
      stage: CertificateStage.unavailable,
    ),
  );
  @override
  Future<ResumeReceipt> recordResume(ResumeIntent intent) async {
    sent.add(intent);
    final existing = receipts[intent.id];
    if (existing != null) return existing;
    final applied = intent.expectedRevision == revision;
    if (applied) {
      revision++;
      position = intent.position;
    }
    final result = ResumeReceipt(
      intent.id,
      intent.lesson,
      applied ? ResumeOutcome.applied : ResumeOutcome.conflict,
    );
    receipts[intent.id] = result;
    if (loseResponse) {
      loseResponse = false;
      throw const LearningFailure(LearningProblem.unavailable);
    }
    return result;
  }

  @override
  Future<void> renew() async {
    expiresAt = expiresAt.add(const Duration(minutes: 10));
  }

  @override
  Future<void> close() async {
    if (closed) return;
    closed = true;
    await events.close();
  }
}

final class FixtureAssessment
    implements AssessmentAccess, AuthorizedAssessment {
  final FixtureLearning? learning;
  FixtureAssessment({
    this.learning,
    this.duration = const Duration(minutes: 10),
  });
  final Duration duration;
  final events = StreamController<LearningProblem>.broadcast();
  final starts = <String>[];
  final submissions = <List<LearnerAnswer>>[];
  bool loseStart = false;
  bool loseSubmit = false;
  bool manual = false;
  bool closed = false;
  bool wrongScope = false;
  AttemptView? current;
  @override
  LessonRef get lesson => wrongScope ? video : assessment;
  @override
  DateTime expiresAt = DateTime.now().add(const Duration(minutes: 10));
  @override
  Stream<LearningProblem> get invalidations => events.stream;
  AssessmentDefinition get definition => AssessmentDefinition(
    lesson: assessment,
    mode: AssessmentMode.exam,
    duration: duration,
    maxAttempts: 2,
    questions: [
      LearnerQuestion(
        id: 'q1',
        prompt: 'اولین گام شناخت محصول چیست؟',
        points: 2,
        options: [
          AnswerOption('a', 'شناخت مسئله'),
          AnswerOption('b', 'انتخاب رنگ'),
        ],
      ),
      LearnerQuestion(
        id: 'q2',
        prompt: 'دلیل انتخاب خود را توضیح دهید.',
        points: 3,
      ),
    ],
  );
  @override
  Future<AuthorizedAssessment> authorize(LessonRef lesson) async => this;
  @override
  Future<AssessmentOverview> overview() async => AssessmentOverview(
    lesson: assessment,
    mode: AssessmentMode.exam,
    allocated: current?.number ?? 0,
    maxAttempts: 2,
    duration: duration,
    current: current,
  );
  @override
  Future<AssessmentSession> start(String requestId) async {
    final replay = starts.contains(requestId);
    starts.add(requestId);
    if (!replay) {
      final number = (current?.number ?? 0) + 1;
      final now = DateTime.now();
      current = AttemptView(
        lesson: assessment,
        id: 'attempt-$number',
        number: number,
        stage: AttemptStage.started,
        serverNow: now,
        deadline: duration == Duration.zero ? null : now.add(duration),
      );
    }
    if (loseStart) {
      loseStart = false;
      throw const LearningFailure(LearningProblem.unavailable);
    }
    return AssessmentSession(definition, current!);
  }

  @override
  Future<AssessmentSession> readAttempt(String id) async =>
      AssessmentSession(definition, current!);
  @override
  Future<AttemptView> submit(String id, List<LearnerAnswer> answers) async {
    submissions.add(answers);
    if (current!.stage == AttemptStage.started) {
      final old = current!;
      current = AttemptView(
        lesson: assessment,
        id: id,
        number: old.number,
        stage: manual ? AttemptStage.submitted : AttemptStage.graded,
        serverNow: DateTime.now(),
        deadline: old.deadline,
        result: manual
            ? null
            : AssessmentResult(earned: 4, possible: 5, passed: true),
        answers: answers,
      );
      if (!manual && learning != null) learning!.graded = true;
    }
    if (loseSubmit) {
      loseSubmit = false;
      throw const LearningFailure(LearningProblem.unavailable);
    }
    return current!;
  }

  @override
  Future<void> renew() async {
    expiresAt = expiresAt.add(const Duration(minutes: 10));
  }

  @override
  Future<void> close() async {
    if (closed) return;
    closed = true;
    await events.close();
  }
}
