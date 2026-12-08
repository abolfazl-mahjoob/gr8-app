import 'library.dart';

/// Validate server-shaped application values before retaining or displaying
/// them. This is defensive consistency checking, not entitlement enforcement.
abstract final class LibraryValidation {
  static Never invalid() =>
      throw const LibraryFailure(LibraryError.invalidResponse);

  static bool _id(String value) =>
      value.isNotEmpty && value.length <= 160 && value.trim() == value;

  static bool validCourseRef(CourseRef ref) =>
      _id(ref.courseId) && _id(ref.versionId);

  static bool validLessonRef(LessonRef ref) =>
      validCourseRef(ref.course) && _id(ref.lessonId);

  static void course(LibraryCourse value) {
    final progress = value.progressPercent;
    if (!validCourseRef(value.ref) ||
        value.title.trim().isEmpty ||
        value.title.length > 200 ||
        value.subtitle.length > 2000 ||
        (value.instructor?.length ?? 0) > 160 ||
        (value.categoryLabel != null &&
            (value.categoryLabel!.trim().isEmpty ||
                value.categoryLabel!.length > 80)) ||
        (value.durationLabel != null &&
            (value.durationLabel!.trim().isEmpty ||
                value.durationLabel!.length > 80)) ||
        (progress != null && (progress < 0 || progress > 100))) {
      invalid();
    }
  }

  static void _lesson(LibraryLesson value, CourseRef course) {
    if (!validLessonRef(value.ref) ||
        value.ref.course != course ||
        value.title.trim().isEmpty ||
        (value.durationSeconds ?? 0) < 0) {
      invalid();
    }
  }

  static LibraryPageData page(LibraryPageData value) {
    final cursor = value.nextCursor;
    if (value.courses.length > 50 ||
        (cursor != null &&
            (cursor.isEmpty ||
                cursor.length > 2048 ||
                value.courses.isEmpty))) {
      invalid();
    }
    final unique = <CourseRef, LibraryCourse>{};
    for (final item in value.courses) {
      course(item);
      if (unique.containsKey(item.ref)) invalid();
      unique[item.ref] = item;
    }
    return LibraryPageData(courses: unique.values, nextCursor: cursor);
  }

  static LibraryCourseDetail courseDetail(
    CourseRef expected,
    LibraryCourseDetail value,
  ) {
    course(value.course);
    if (!validCourseRef(expected) || value.course.ref != expected) invalid();
    if (value.course.access != LibraryAccess.allowed) {
      if (value.sections.isNotEmpty || value.resume != null) invalid();
      return value;
    }
    if (value.sections.length > 200) invalid();
    final sections = <String>{};
    final lessons = <LessonRef, LibraryLesson>{};
    for (final section in value.sections) {
      if (!_id(section.id) ||
          section.title.trim().isEmpty ||
          !sections.add(section.id)) {
        invalid();
      }
      for (final lesson in section.lessons) {
        _lesson(lesson, expected);
        if (lessons.containsKey(lesson.ref) || lessons.length >= 1000) {
          invalid();
        }
        lessons[lesson.ref] = lesson;
      }
    }
    final resume = value.resume;
    if (resume != null && lessons[resume]?.access != LibraryAccess.allowed) {
      invalid();
    }
    return value;
  }

  static LibraryLessonDetail lessonDetail(
    LessonRef expected,
    LibraryLessonDetail value,
  ) {
    if (!validLessonRef(expected) || value.ref != expected) invalid();
    if (value.access != LibraryAccess.allowed) {
      if (value.lesson != null || value.resumePositionSeconds != null) {
        invalid();
      }
      return value;
    }
    final lesson = value.lesson;
    if (lesson == null) invalid();
    _lesson(lesson, expected.course);
    if (lesson.ref != expected || lesson.access != LibraryAccess.allowed) {
      invalid();
    }
    final position = value.resumePositionSeconds;
    final duration = lesson.durationSeconds;
    if (position != null &&
        (position < 0 || (duration != null && position > duration))) {
      invalid();
    }
    return value;
  }

  static List<LibrarySubscription> subscriptions(
    List<LibrarySubscription> values,
  ) {
    if (values.length > 100) invalid();
    final ids = <String>{};
    for (final item in values) {
      if (!_id(item.id) || !ids.add(item.id) || item.title.trim().isEmpty) {
        invalid();
      }
    }
    return List.unmodifiable(values);
  }
}
