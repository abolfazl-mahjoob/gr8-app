/// Application-level values only; not a new HTTP contract. The future
/// reviewed SDK adapter must bind every request to the current native session.
typedef CourseRef = ({String courseId, String versionId});
typedef LessonRef = ({CourseRef course, String lessonId});

enum LibraryAccess { allowed, denied, expired }

enum LibraryFilter { all, active, completed }

/// Reviewed presentation category; absent means neutral artwork.
enum CourseCoverKind { technology, language, design }

enum LessonKind { video, audio, document, text, assessment, live, other }

enum SubscriptionStatus { active, pending, expired, cancelled }

enum LibraryError { unavailable, denied, expired, rateLimited, invalidResponse }

final class LibraryFailure implements Exception {
  const LibraryFailure(this.kind);
  final LibraryError kind;
}

final class LibraryQuery {
  const LibraryQuery({this.term = '', this.filter = LibraryFilter.all});
  final String term;
  final LibraryFilter filter;
}

final class LibraryCourse {
  const LibraryCourse({
    required this.ref,
    required this.title,
    required this.subtitle,
    required this.access,
    this.progressPercent,
    this.instructor,
    this.coverKind,
    this.categoryLabel,
    this.durationLabel,
  });

  final CourseRef ref;
  final String title;
  final String subtitle;
  final LibraryAccess access;

  /// Server-reported display value; never an authorization or completion rule.
  final int? progressPercent;
  final String? instructor;
  final CourseCoverKind? coverKind;
  final String? categoryLabel;
  final String? durationLabel;
}

final class LibraryPageData {
  LibraryPageData({required Iterable<LibraryCourse> courses, this.nextCursor})
    : courses = List.unmodifiable(courses);

  final List<LibraryCourse> courses;
  final String? nextCursor;
}

final class LibraryLesson {
  const LibraryLesson({
    required this.ref,
    required this.title,
    required this.kind,
    required this.access,
    this.durationSeconds,
    this.completed,
  });

  final LessonRef ref;
  final String title;
  final LessonKind kind;
  final LibraryAccess access;
  final int? durationSeconds;
  final bool? completed;
}

final class LibrarySection {
  LibrarySection({
    required this.id,
    required this.title,
    required Iterable<LibraryLesson> lessons,
  }) : lessons = List.unmodifiable(lessons);

  final String id;
  final String title;
  final List<LibraryLesson> lessons;
}

final class LibraryCourseDetail {
  LibraryCourseDetail({
    required this.course,
    required Iterable<LibrarySection> sections,
    this.resume,
  }) : sections = List.unmodifiable(sections);

  final LibraryCourse course;
  final List<LibrarySection> sections;

  /// Exact server-selected version-scoped lesson. Null means no resume target.
  final LessonRef? resume;
}

final class LibraryLessonDetail {
  const LibraryLessonDetail({
    required this.ref,
    required this.access,
    this.lesson,
    this.resumePositionSeconds,
  });

  final LessonRef ref;
  final LibraryAccess access;

  /// No content URLs, keys, licenses, media tokens or protected file bytes.
  final LibraryLesson? lesson;
  final int? resumePositionSeconds;
}

final class LibrarySubscription {
  const LibrarySubscription({
    required this.id,
    required this.title,
    required this.status,
    this.endsAt,
  });

  final String id;
  final String title;
  final SubscriptionStatus status;
  final DateTime? endsAt;
}

/// A future SDK adapter owns authentication and server authorization. No
/// client-side subscription, purchase or progress inference may grant access.
abstract interface class LibrarySource {
  Future<LibraryPageData> readLibrary(LibraryQuery query, {String? cursor});
  Future<LibraryCourseDetail> readCourse(CourseRef ref);
  Future<LibraryLessonDetail> readLesson(LessonRef ref);
  Future<List<LibrarySubscription>> readSubscriptions();
}

final class UnavailableLibrarySource implements LibrarySource {
  const UnavailableLibrarySource();

  @override
  Future<LibraryPageData> readLibrary(
    LibraryQuery query, {
    String? cursor,
  }) async => throw const LibraryFailure(LibraryError.unavailable);

  @override
  Future<LibraryCourseDetail> readCourse(CourseRef ref) async =>
      throw const LibraryFailure(LibraryError.unavailable);

  @override
  Future<LibraryLessonDetail> readLesson(LessonRef ref) async =>
      throw const LibraryFailure(LibraryError.unavailable);

  @override
  Future<List<LibrarySubscription>> readSubscriptions() async =>
      throw const LibraryFailure(LibraryError.unavailable);
}
