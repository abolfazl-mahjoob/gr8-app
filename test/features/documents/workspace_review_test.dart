import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/app/router/learner_destinations.dart';
import 'package:gr8_app/design_system/components/gr8_brand_mark.dart';
import 'package:gr8_app/design_system/layouts/gr8_workspace.dart';
import 'package:gr8_app/design_system/theme/app_theme.dart';
import 'package:gr8_app/features/documents/domain/document.dart';
import 'package:gr8_app/features/library/presentation/course_workspace.dart';

import '../../support/brand_review.dart';
import 'document_fixture.dart';

const capture = bool.fromEnvironment('GR8_CAPTURE_READER');
const surface = Key('reader-review');

Future<void> ready(WidgetTester tester, Finder target) async {
  for (var i = 0; i < 80; i++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 25));
    });
    await tester.pump(const Duration(milliseconds: 25));
    if (target.evaluate().isNotEmpty) return;
  }
  expect(target, findsOneWidget);
}

Future<void> save(WidgetTester tester, String name) => saveReview(
  tester,
  name,
  capture: capture,
  surface: surface,
  directoryName: 'reader-review',
);

void main() {
  testWidgets(
    'approved workspace on desktop and mobile, highlight, focus and lesson switch',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await prepareReviewFonts(tester, capture: capture);
      final fixture = (await tester.runAsync(createReaderFixture))!;
      final access = FixtureDocumentAccess(fixture);
      final library = ReaderLibrary();
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(
        RepaintBoundary(
          key: surface,
          child: MaterialApp(
            locale: const Locale('fa'),
            supportedLocales: const [Locale('fa')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: buildAppTheme(Brightness.dark),
            home: RepositoryProvider.value(
              value: const LearnerFeatures(discovery: false, library: true),
              child: CourseWorkspacePage(
                library: library,
                course: readerCourse,
                documents: access,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('course-syllabus')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey(readerLesson)));
      await ready(tester, find.byKey(const Key('reader-page-surface')));
      expect(library.reads, [readerLesson]);
      final panel = find.byKey(const Key('course-syllabus'));
      final syllabusButton = find.byKey(const Key('course-open-syllabus'));
      expect(syllabusButton, findsNothing);
      final header = find.byType(Gr8WorkspaceHeader);
      expect(header, findsOneWidget);
      final logo = find.descendant(
        of: header,
        matching: find.byType(Gr8BrandMark),
      );
      final back = find.descendant(
        of: header,
        matching: find.byWidgetPredicate(
          (widget) => widget is Gr8IconAction && widget.tooltip == 'بازگشت',
        ),
      );
      expect(back, findsOneWidget);
      expect(tester.getCenter(logo).dx, greaterThan(720));
      final paper = find.byKey(const Key('reader-page-surface'));
      expect(
        tester.getRect(panel).left,
        greaterThan(tester.getRect(paper).right),
      );
      await save(tester, '01-desktop-reader');
      await tester.tap(find.byTooltip('انتخاب متن'));
      await tester.pump();
      final word = fixture.words.first;
      final rect = tester.getRect(paper);
      await tester.tapAt(
        Offset(
          rect.left + rect.width * (word.box.left + word.box.right) / 2,
          rect.top + rect.height * (word.box.top + word.box.bottom) / 2,
        ),
      );
      await tester.pump();
      expect(find.byTooltip('رنگ 1'), findsOneWidget);
      await tester.tap(find.byTooltip('رنگ 1'));
      await tester.pumpAndSettle();
      expect(access.marks.single.kind, MarkKind.highlight);
      await save(tester, '02-desktop-highlight');
      await tester.tap(find.byTooltip('یادداشت‌ها'));
      await tester.pumpAndSettle();
      await save(tester, '03-desktop-notes');
      final pageElement = tester.element(paper);
      await tester.tap(find.byTooltip('تمرکز مطالعه'));
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
      expect(paper, findsOneWidget);
      expect(tester.element(paper), same(pageElement));
      expect(access.sessions.length, 1);
      expect(access.sessions.single.closed, isFalse);
      await tester.tap(find.byTooltip('خروج از حالت تمرکز'));
      await tester.pumpAndSettle();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
      expect(paper, findsOneWidget);
      expect(tester.element(paper), same(pageElement));
      expect(access.sessions.length, 1);
      expect(access.sessions.single.closed, isFalse);
      expect(access.marks.single.kind, MarkKind.highlight);
      expect(syllabusButton, findsOneWidget);
      expect(find.byKey(const Key('lesson-completion-card')), findsOneWidget);
      expect(find.byKey(const Key('lesson-three-way-nav')), findsOneWidget);
      expect(find.byKey(const Key('lesson-note-card')), findsOneWidget);
      await save(tester, '04-mobile-reader');
      await tester.tap(find.text('سرفصل‌ها'));
      await tester.pumpAndSettle();
      expect(panel, findsOneWidget);
      await save(tester, '05-mobile-syllabus');
      await tester.tap(find.byKey(const ValueKey(audioLesson)));
      await tester.pumpAndSettle();
      expect(paper, findsNothing);
      expect(access.sessions.single.closed, isTrue);
      expect(
        find.text('نمایش محتوای درس در این نسخه در دسترس نیست.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('بازگشت'));
      await tester.pumpAndSettle();
      expect(panel, findsOneWidget);
      await save(tester, '06-mobile-course');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
