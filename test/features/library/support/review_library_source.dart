import 'package:gr8_app/features/library/domain/library.dart';

const courseRef = (courseId: 'sample-course', versionId: 'sample-version');
const lockedRef = (courseId: 'locked-course', versionId: 'locked-version');
const lessonRef = (course: courseRef, lessonId: 'sample-lesson');
const lockedLessonRef = (course: courseRef, lessonId: 'locked-lesson');

const sampleCourse = LibraryCourse(
  ref: courseRef,
  title: 'مبانی طراحی تجربه کاربری',
  subtitle: 'از شناخت کاربر تا ساخت تجربه بهتر',
  access: LibraryAccess.allowed,
  progressPercent: 35,
  instructor: 'مدرس نمونه',
  coverKind: CourseCoverKind.design,
  categoryLabel: 'هنر و طراحی',
  durationLabel: '۶ ساعت',
);
const lockedCourse = LibraryCourse(
  ref: lockedRef,
  title: 'طراحی محصول پیشرفته',
  subtitle: 'دسترسی این دوره منقضی شده است.',
  access: LibraryAccess.expired,
  coverKind: CourseCoverKind.technology,
  categoryLabel: 'برنامه‌نویسی',
);
const sampleLesson = LibraryLesson(
  ref: lessonRef,
  title: 'شناخت مسئله',
  kind: LessonKind.video,
  access: LibraryAccess.allowed,
  durationSeconds: 900,
);

LibraryCourseDetail sampleDetail() => LibraryCourseDetail(
  course: sampleCourse,
  sections: [
    LibrarySection(
      id: 'section-1',
      title: 'مبانی و شروع یادگیری',
      lessons: const [
        sampleLesson,
        LibraryLesson(
          ref: lockedLessonRef,
          title: 'تحلیل مسیر کاربر',
          kind: LessonKind.document,
          access: LibraryAccess.denied,
        ),
      ],
    ),
  ],
  resume: lessonRef,
);

/// Synthetic test fixture, never registered by the real application.
final class ReviewLibrarySource implements LibrarySource {
  ReviewLibrarySource({this.completeFirstPage = false});

  final bool completeFirstPage;
  final queries = <LibraryQuery>[];
  final courseReads = <CourseRef>[];
  final lessonReads = <LessonRef>[];
  bool failNext = false;
  bool revokeCourse = false;
  bool revokeLesson = false;
  int subscriptionReads = 0;

  @override
  Future<LibraryPageData> readLibrary(
    LibraryQuery query, {
    String? cursor,
  }) async {
    queries.add(query);
    if (failNext) {
      failNext = false;
      throw const LibraryFailure(LibraryError.unavailable);
    }
    if (query.term == 'no-match' || query.filter == LibraryFilter.completed) {
      return LibraryPageData(courses: []);
    }
    if (cursor != null) {
      return LibraryPageData(
        courses: const [
          LibraryCourse(
            ref: (courseId: 'more-course', versionId: 'more-version'),
            title: 'تفکر محصول',
            subtitle: 'تعریف ارزش برای کاربر',
            access: LibraryAccess.allowed,
            progressPercent: 70,
          ),
        ],
      );
    }
    if (completeFirstPage && query.filter == LibraryFilter.all) {
      return LibraryPageData(
        courses: const [
          sampleCourse,
          LibraryCourse(
            ref: (courseId: 'home-active', versionId: 'home-active-v1'),
            title: 'مبانی توسعه نرم‌افزار',
            subtitle: 'دوره نمونه دوم',
            access: LibraryAccess.allowed,
            progressPercent: 25,
          ),
          LibraryCourse(
            ref: (courseId: 'home-completed', versionId: 'home-completed-v1'),
            title: 'تفکر طراحی',
            subtitle: 'دوره نمونه تکمیل‌شده',
            access: LibraryAccess.allowed,
            progressPercent: 100,
          ),
        ],
      );
    }
    return LibraryPageData(
      courses: query.filter == LibraryFilter.active
          ? const [sampleCourse]
          : const [sampleCourse, lockedCourse],
      nextCursor: query.filter == LibraryFilter.all ? 'next' : null,
    );
  }

  @override
  Future<LibraryCourseDetail> readCourse(CourseRef ref) async {
    courseReads.add(ref);
    if (ref == lockedRef) {
      return LibraryCourseDetail(course: lockedCourse, sections: []);
    }
    if (ref != courseRef) throw const LibraryFailure(LibraryError.denied);
    if (revokeCourse) {
      return LibraryCourseDetail(
        course: const LibraryCourse(
          ref: courseRef,
          title: 'مبانی طراحی تجربه کاربری',
          subtitle: '',
          access: LibraryAccess.denied,
        ),
        sections: [],
      );
    }
    return sampleDetail();
  }

  @override
  Future<LibraryLessonDetail> readLesson(LessonRef ref) async {
    lessonReads.add(ref);
    if (ref != lessonRef || revokeLesson || revokeCourse) {
      return LibraryLessonDetail(ref: ref, access: LibraryAccess.denied);
    }
    return const LibraryLessonDetail(
      ref: lessonRef,
      access: LibraryAccess.allowed,
      lesson: sampleLesson,
      resumePositionSeconds: 180,
    );
  }

  @override
  Future<List<LibrarySubscription>> readSubscriptions() async {
    subscriptionReads++;
    return [
      LibrarySubscription(
        id: 'sample-plan',
        title: 'اشتراک آموزشی نمونه',
        status: SubscriptionStatus.active,
        endsAt: DateTime.utc(2030, 1, 1),
      ),
      const LibrarySubscription(
        id: 'expired-plan',
        title: 'اشتراک قبلی نمونه',
        status: SubscriptionStatus.expired,
      ),
    ];
  }
}
