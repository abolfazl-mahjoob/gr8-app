import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/app/router/learner_destinations.dart';
import 'package:gr8_app/design_system/theme/app_theme.dart';
import 'package:gr8_app/features/library/presentation/course_workspace.dart';

import '../../support/brand_review.dart';
import '../learning/learning_fixture.dart';

const capture = bool.fromEnvironment('GR8_CAPTURE_ASSESSMENT');
const surface = Key('assessment-review');

Future<void> save(WidgetTester tester, String name) => saveReview(
  tester,
  name,
  capture: capture,
  surface: surface,
  directoryName: 'assessment-review',
);

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'course assessment flow and responsive server-authoritative result',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await prepareReviewFonts(tester, capture: capture);
      final learning = FixtureLearning();
      final source = FixtureAssessment(learning: learning);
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
                library: LearningLibrary(),
                course: course,
                learning: learning,
                assessment: source,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('پیشرفت دوره: 0٪'), findsOneWidget);
      await tap(tester, find.byKey(const ValueKey(assessment)));
      expect(find.byKey(const Key('assessment-start')), findsOneWidget);
      await save(tester, '01-assessment-desktop');
      await tap(tester, find.byKey(const Key('assessment-start')));
      expect(find.byKey(const Key('assessment-timer')), findsOneWidget);
      await tap(tester, find.byKey(const ValueKey('a')));
      await save(tester, '02-assessment-question');
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpAndSettle();
      expect(source.starts.length, 1);
      await tap(tester, find.text('سؤال بعد'));
      await tester.enterText(
        find.byKey(const Key('assessment-essay')),
        'شناخت مسئله و نیاز کاربر',
      );
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await save(tester, '03-assessment-mobile-essay');
      await tap(tester, find.byKey(const Key('assessment-submit')));
      await tap(tester, find.text('ارسال نهایی'));
      expect(find.text('قبول شده‌اید'), findsOneWidget);
      expect(find.text('4 / 5'), findsOneWidget);
      expect(source.submissions.length, 1);
      await save(tester, '04-assessment-result');
      await tap(tester, find.text('سرفصل‌ها'));
      expect(find.text('پیشرفت دوره: 50٪'), findsOneWidget);
      await save(tester, '05-assessment-progress');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
