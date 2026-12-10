import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/library/domain/library.dart';
import 'package:gr8_app/features/library/domain/library_validation.dart';
import 'package:gr8_app/features/library/presentation/library_bloc.dart';

import 'support/review_library_source.dart';

final class ControlledLibrary implements LibrarySource {
  final requests =
      <
        ({
          LibraryQuery query,
          String? cursor,
          Completer<LibraryPageData> result,
        })
      >[];

  @override
  Future<LibraryPageData> readLibrary(LibraryQuery query, {String? cursor}) {
    final result = Completer<LibraryPageData>();
    requests.add((query: query, cursor: cursor, result: result));
    return result.future;
  }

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

final invalid = isA<LibraryFailure>().having(
  (failure) => failure.kind,
  'kind',
  LibraryError.invalidResponse,
);

void main() {
  test('valid course curriculum and exact server resume target', () {
    final detail = LibraryValidation.courseDetail(courseRef, sampleDetail());
    expect(detail.resume, lessonRef);
    expect(detail.sections.single.lessons.last.access, LibraryAccess.denied);
  });

  test('wrong version or course is rejected', () {
    expect(
      () => LibraryValidation.courseDetail(lockedRef, sampleDetail()),
      throwsA(invalid),
    );
  });

  test('denied course may not contain any curriculum or resume', () {
    expect(
      () => LibraryValidation.courseDetail(
        lockedRef,
        LibraryCourseDetail(
          course: lockedCourse,
          sections: sampleDetail().sections,
        ),
      ),
      throwsA(invalid),
    );
    expect(
      () => LibraryValidation.courseDetail(
        lockedRef,
        LibraryCourseDetail(
          course: lockedCourse,
          sections: [],
          resume: lessonRef,
        ),
      ),
      throwsA(invalid),
    );
  });

  test('resume must target an allowed lesson in exact curriculum', () {
    for (final resume in [
      lockedLessonRef,
      (course: lockedRef, lessonId: 'other'),
      (course: courseRef, lessonId: 'missing'),
    ]) {
      expect(
        () => LibraryValidation.courseDetail(
          courseRef,
          LibraryCourseDetail(
            course: sampleCourse,
            sections: sampleDetail().sections,
            resume: resume,
          ),
        ),
        throwsA(invalid),
      );
    }
  });

  test('duplicate sections and wrong-version lesson fail closed', () {
    final section = sampleDetail().sections.single;
    expect(
      () => LibraryValidation.courseDetail(
        courseRef,
        LibraryCourseDetail(course: sampleCourse, sections: [section, section]),
      ),
      throwsA(invalid),
    );
    expect(
      () => LibraryValidation.courseDetail(
        courseRef,
        LibraryCourseDetail(
          course: sampleCourse,
          sections: [
            LibrarySection(
              id: 'bad',
              title: 'Section',
              lessons: const [
                LibraryLesson(
                  ref: (course: lockedRef, lessonId: 'bad'),
                  title: 'Lesson',
                  kind: LessonKind.text,
                  access: LibraryAccess.allowed,
                ),
              ],
            ),
          ],
        ),
      ),
      throwsA(invalid),
    );
  });

  test('lesson cannot reuse previous grant or metadata when denied', () {
    expect(
      () => LibraryValidation.lessonDetail(
        lessonRef,
        const LibraryLessonDetail(
          ref: lessonRef,
          access: LibraryAccess.denied,
          lesson: sampleLesson,
        ),
      ),
      throwsA(invalid),
    );
    expect(
      () => LibraryValidation.lessonDetail(
        lockedLessonRef,
        const LibraryLessonDetail(
          ref: lessonRef,
          access: LibraryAccess.allowed,
          lesson: sampleLesson,
        ),
      ),
      throwsA(invalid),
    );
    final denied = LibraryValidation.lessonDetail(
      lessonRef,
      const LibraryLessonDetail(ref: lessonRef, access: LibraryAccess.denied),
    );
    expect(denied.lesson, isNull);
  });

  test('invalid resume position and malformed progress are rejected', () {
    expect(
      () => LibraryValidation.lessonDetail(
        lessonRef,
        const LibraryLessonDetail(
          ref: lessonRef,
          access: LibraryAccess.allowed,
          lesson: sampleLesson,
          resumePositionSeconds: 901,
        ),
      ),
      throwsA(invalid),
    );
    expect(
      () => LibraryValidation.page(
        LibraryPageData(
          courses: const [
            LibraryCourse(
              ref: courseRef,
              title: 'Course',
              subtitle: '',
              access: LibraryAccess.allowed,
              progressPercent: 101,
            ),
          ],
        ),
      ),
      throwsA(invalid),
    );
  });

  test(
    'pagination cannot contain duplicate identities or an empty next page',
    () {
      expect(
        () => LibraryValidation.page(
          LibraryPageData(courses: const [sampleCourse, sampleCourse]),
        ),
        throwsA(invalid),
      );
      expect(
        () => LibraryValidation.page(
          LibraryPageData(courses: [], nextCursor: 'next'),
        ),
        throwsA(invalid),
      );
    },
  );

  test(
    'duplicate subscription ids are invalid; active plan is not a grant',
    () {
      const plan = LibrarySubscription(
        id: 'id',
        title: 'Plan',
        status: SubscriptionStatus.active,
      );
      expect(
        () => LibraryValidation.subscriptions([plan, plan]),
        throwsA(invalid),
      );
      expect(
        LibraryValidation.subscriptions([plan]).single.status,
        SubscriptionStatus.active,
      );
      expect(
        LibraryValidation.courseDetail(
          lockedRef,
          LibraryCourseDetail(course: lockedCourse, sections: []),
        ).course.access,
        LibraryAccess.expired,
      );
    },
  );

  test('retained library rows never exceed 500 after a full page', () async {
    final source = ControlledLibrary();
    final bloc = LibraryListBloc(source);
    addTearDown(bloc.close);
    LibraryPageData page(int start, int count) => LibraryPageData(
      courses: [
        for (var i = start; i < start + count; i++)
          LibraryCourse(
            ref: (courseId: 'course-$i', versionId: 'v'),
            title: 'Course $i',
            subtitle: '',
            access: LibraryAccess.allowed,
          ),
      ],
      nextCursor: 'cursor-${start + count}',
    );
    final initial = bloc.load(const LibraryQuery());
    source.requests.last.result.complete(page(0, 40));
    await initial;
    for (var start = 40; start < 500; start += 50) {
      final next = bloc.next();
      source.requests.last.result.complete(page(start, 50));
      await next;
    }
    expect(bloc.state.courses, hasLength(500));
    expect(bloc.state.courses.last.ref.courseId, 'course-499');
    expect(bloc.state.nextCursor, isNull);
  });

  test('latest query wins and stale pages cannot leak', () async {
    final source = ControlledLibrary();
    final bloc = LibraryListBloc(source);
    addTearDown(bloc.close);
    final old = bloc.load(const LibraryQuery());
    final next = bloc.load(const LibraryQuery(term: 'new'));
    source.requests[1].result.complete(
      LibraryPageData(courses: [lockedCourse]),
    );
    await next;
    source.requests[0].result.complete(
      LibraryPageData(courses: [sampleCourse]),
    );
    await old;
    expect(bloc.state.courses.single.ref, lockedRef);
    expect(bloc.state.query.term, 'new');
  });

  test('page denial clears old data; retry re-reads from first page', () async {
    final source = ControlledLibrary();
    final bloc = LibraryListBloc(source);
    addTearDown(bloc.close);
    final first = bloc.load(const LibraryQuery());
    source.requests[0].result.complete(
      LibraryPageData(courses: [sampleCourse], nextCursor: 'next'),
    );
    await first;
    final page = bloc.next();
    await bloc.next();
    expect(source.requests, hasLength(2));
    source.requests[1].result.completeError(
      const LibraryFailure(LibraryError.denied),
    );
    await page;
    expect(bloc.state.stage, LibraryStage.failed);
    expect(bloc.state.courses, isEmpty);
    final retry = bloc.load(bloc.state.query);
    expect(source.requests.last.cursor, isNull);
    source.requests.last.result.complete(LibraryPageData(courses: []));
    await retry;
    expect(bloc.state.stage, LibraryStage.ready);
  });

  test(
    'paging retry preserves rows, deduplicates updates, rejects repeated cursor',
    () async {
      final source = ControlledLibrary();
      final bloc = LibraryListBloc(source);
      addTearDown(bloc.close);
      final first = bloc.load(const LibraryQuery());
      source.requests[0].result.complete(
        LibraryPageData(courses: [sampleCourse], nextCursor: 'next'),
      );
      await first;
      final page = bloc.next();
      source.requests[1].result.complete(
        LibraryPageData(courses: [lockedCourse], nextCursor: 'next'),
      );
      await page;
      expect(bloc.state.pageError, LibraryError.invalidResponse);
      expect(bloc.state.courses.single.ref, courseRef);
      final retry = bloc.next();
      source.requests[2].result.complete(
        LibraryPageData(courses: [sampleCourse, lockedCourse]),
      );
      await retry;
      expect(bloc.state.courses.map((c) => c.ref), [courseRef, lockedRef]);
      expect(bloc.state.nextCursor, isNull);
    },
  );

  test(
    'refresh removes prior lesson metadata before denied response',
    () async {
      final source = ReviewLibrarySource();
      final bloc = LibraryLoadBloc<LibraryLessonDetail>(
        () async => LibraryValidation.lessonDetail(
          lessonRef,
          await source.readLesson(lessonRef),
        ),
      );
      addTearDown(bloc.close);
      await bloc.load();
      expect(bloc.state.value?.lesson, sampleLesson);
      source.revokeLesson = true;
      final reload = bloc.load();
      expect(bloc.state.value, isNull);
      await reload;
      expect(bloc.state.value?.access, LibraryAccess.denied);
      expect(bloc.state.value?.lesson, isNull);
    },
  );

  test('disposed route ignores late authorization result', () async {
    final pending = Completer<LibraryLessonDetail>();
    final bloc = LibraryLoadBloc<LibraryLessonDetail>(() => pending.future);
    final read = bloc.load();
    await bloc.close();
    pending.complete(
      const LibraryLessonDetail(
        ref: lessonRef,
        access: LibraryAccess.allowed,
        lesson: sampleLesson,
      ),
    );
    await read;
    expect(bloc.isClosed, isTrue);
    expect(bloc.state.value, isNull);
  });

  test(
    'unconfigured source never returns invented subscriptions or access',
    () async {
      const source = UnavailableLibrarySource();
      await expectLater(
        source.readLibrary(const LibraryQuery()),
        throwsA(isA<LibraryFailure>()),
      );
      await expectLater(
        source.readCourse(courseRef),
        throwsA(isA<LibraryFailure>()),
      );
      await expectLater(
        source.readLesson(lessonRef),
        throwsA(isA<LibraryFailure>()),
      );
      await expectLater(
        source.readSubscriptions(),
        throwsA(isA<LibraryFailure>()),
      );
    },
  );
}
