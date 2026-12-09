import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gr8_app/app/app.dart';
import 'package:gr8_app/app/bootstrap/dependencies.dart';
import 'package:gr8_app/features/auth/data/identity_repository.dart';

import '../../support/brand_review.dart';
import '../auth/support/test_identity.dart';
import '../discovery/support/review_source.dart';
import 'support/review_library_source.dart';

const _capture = bool.fromEnvironment('GR8_CAPTURE_LIBRARY');
const _surface = Key('library-review-surface');

Future<void> _save(WidgetTester tester, String name) => saveReview(
  tester,
  name,
  capture: _capture,
  surface: _surface,
  directoryName: 'library-review',
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _go(WidgetTester tester, String route, {Object? extra}) async {
  services<GoRouter>().go(route, extra: extra);
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('identity-address')),
    '۰۹۱۲۳۴۵۶۷۸۹',
  );
  await _tap(tester, find.byKey(const Key('identity-request')));
  await tester.enterText(find.byKey(const Key('identity-code')), '۱۲۳۴۵۶');
  await _tap(tester, find.byKey(const Key('identity-verify')));
}

void main() {
  testWidgets(
    'library, entitlement denial, resume, subscriptions and responsive UI',
    (tester) async {
      addTearDown(GetIt.instance.reset);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      addTearDown(
        tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
      );
      addTearDown(
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
      );
      await prepareReviewFonts(tester, capture: _capture);
      await tester.binding.setSurfaceSize(const Size(390, 844));
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.light;
      final gateway = TestGateway(DateTime.now());
      final source = ReviewLibrarySource();
      configureDependencies(
        identity: IdentityRepository(
          gateway: gateway,
          vault: TestVault(),
          now: () => gateway.now,
        ),
        library: source,
        discovery: ReviewDiscoverySource(),
      );
      await tester.pumpWidget(
        const RepaintBoundary(key: _surface, child: Gr8App()),
      );
      await tester.pumpAndSettle();
      await _go(tester, '/library-lesson', extra: lessonRef);
      expect(find.byKey(const Key('identity-address')), findsOneWidget);
      expect(source.lessonReads, isEmpty);
      await _login(tester);
      await _go(tester, '/player', extra: lessonRef);
      expect(find.text('کتابخانه یادگیری من'), findsOneWidget);
      await _go(tester, '/library');
      expect(find.text('کتابخانه یادگیری من'), findsOneWidget);
      expect(find.text('۳۵٪ تکمیل شده'), findsOneWidget);
      final bottom = find.byKey(const Key('gr8-bottom-navigation'));
      expect(bottom, findsOneWidget);
      expect(
        find.descendant(of: bottom, matching: find.text('دوره‌ها')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bottom, matching: find.text('پیشنهادها')),
        findsNothing,
      );
      await _save(tester, '01-library-mobile');

      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('gr8-side-navigation')), findsOneWidget);
      await _save(tester, '02-library-desktop-light');
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.dark;
      await tester.pumpAndSettle();
      await _save(tester, '03-library-desktop-dark');

      await _tap(tester, find.byKey(const Key('library-next')));
      expect(find.text('تفکر محصول'), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey('library-filter-completed')),
      );
      expect(find.text('دوره‌ای پیدا نشد'), findsOneWidget);
      source.failNext = true;
      await _tap(tester, find.byKey(const ValueKey('library-filter-all')));
      expect(find.text('ارتباط با کتابخانه برقرار نیست.'), findsOneWidget);
      await _save(tester, '04-library-error');
      await _tap(tester, find.text('تلاش دوباره'));

      await _tap(tester, find.text('مبانی طراحی تجربه کاربری'));
      expect(source.courseReads.last, courseRef);
      expect(find.text('سرفصل‌ها'), findsOneWidget);
      final cover = find.byKey(const Key('reference-course-cover'));
      expect(tester.getSize(cover).height, 160);
      expect(
        tester.getTopLeft(cover).dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const Key('reference-course-access')))
              .dy,
        ),
      );
      expect(
        tester
            .getTopLeft(find.byKey(const Key('reference-course-progress')))
            .dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('reference-course-path'))).dy,
        ),
      );
      await _save(tester, '05-course-desktop');
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpAndSettle();
      expect(tester.getSize(cover).height, 160);
      await _save(tester, '06-course-mobile');
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.light;
      await tester.pumpAndSettle();
      await _save(tester, '14-course-mobile-light');
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpAndSettle();
      await _save(tester, '15-course-desktop-light');
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.byKey(const ValueKey('section-toggle-section-1')),
      );
      expect(find.text('شناخت مسئله'), findsNothing);
      await _tap(
        tester,
        find.byKey(const ValueKey('section-toggle-section-1')),
      );
      expect(find.text('شناخت مسئله'), findsOneWidget);
      await _tap(tester, find.text('مسیر یادگیری تعاملی'));
      expect(find.text('قدم پیشنهادی بعدی'), findsOneWidget);
      expect(find.byKey(const ValueKey('path-locked-lesson')), findsOneWidget);
      final lockedPath = tester.widget<InkWell>(
        find.byKey(const ValueKey('path-locked-lesson')),
      );
      expect(lockedPath.onTap, isNull);
      await _save(tester, '12-course-path-mobile');
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpAndSettle();
      await _save(tester, '13-course-path-desktop');
      await _tap(tester, find.byKey(const Key('course-path-list')));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('library-resume')));
      expect(source.lessonReads.last, lessonRef);
      expect(find.text('شناخت مسئله'), findsOneWidget);
      expect(
        find.text('نمایش محتوای درس در این نسخه در دسترس نیست.'),
        findsOneWidget,
      );
      await _save(tester, '07-lesson-mobile');
      source.revokeLesson = true;
      await _tap(tester, find.byTooltip('به‌روزرسانی'));
      expect(find.text('دسترسی محدود'), findsOneWidget);
      expect(find.text('شناخت مسئله'), findsNothing);
      await _save(tester, '08-lesson-denied');
      await _tap(tester, find.byTooltip('بازگشت'));
      expect(find.text('سرفصل‌ها'), findsOneWidget);
      source.revokeCourse = true;
      await _tap(tester, find.byTooltip('به‌روزرسانی'));
      expect(find.text('سرفصل‌ها'), findsNothing);
      expect(find.byKey(const Key('library-resume')), findsNothing);

      await _go(tester, '/library');
      await _tap(tester, find.text('طراحی محصول پیشرفته'));
      expect(source.courseReads.last, lockedRef);
      expect(find.text('دسترسی منقضی شده'), findsOneWidget);
      expect(find.text('سرفصل‌ها'), findsNothing);
      await _save(tester, '09-course-locked');
      await _tap(tester, find.text('بررسی اشتراک‌ها'));
      expect(source.subscriptionReads, 1);
      expect(find.text('اشتراک آموزشی نمونه'), findsOneWidget);
      await _save(tester, '10-subscriptions');
      await _go(tester, '/library-lesson', extra: lockedLessonRef);
      expect(find.text('دسترسی محدود'), findsOneWidget);
      expect(find.text('اشتراک آموزشی نمونه'), findsNothing);

      await _go(tester, '/library-course');
      expect(find.text('کتابخانه یادگیری من'), findsOneWidget);
      await tester.binding.setSurfaceSize(const Size(320, 640));
      tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      await _save(tester, '11-library-large-text');
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpAndSettle();
      await _go(tester, '/account');
      await _tap(tester, find.byKey(const Key('identity-logout')));
      final readCount = source.lessonReads.length;
      await _go(tester, '/library-lesson', extra: lessonRef);
      expect(find.byKey(const Key('identity-address')), findsOneWidget);
      expect(source.lessonReads.length, readCount);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('library can be enabled independently of discovery', (
    tester,
  ) async {
    addTearDown(GetIt.instance.reset);
    final gateway = TestGateway(DateTime.now());
    configureDependencies(
      identity: IdentityRepository(gateway: gateway, vault: TestVault()),
      library: ReviewLibrarySource(),
    );
    await tester.pumpWidget(const Gr8App());
    await tester.pumpAndSettle();
    await _login(tester);
    expect(find.text('کتابخانه یادگیری من'), findsOneWidget);
    await _go(tester, '/search');
    expect(find.text('کتابخانه یادگیری من'), findsOneWidget);
    expect(find.byKey(const Key('discovery-query')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
