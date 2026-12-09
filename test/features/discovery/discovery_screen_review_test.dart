import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gr8_app/app/app.dart';
import 'package:gr8_app/app/bootstrap/dependencies.dart';
import 'package:gr8_app/features/auth/data/identity_repository.dart';
import 'package:gr8_app/features/auth/domain/identity.dart';
import 'package:gr8_app/features/communication/domain/activity.dart';
import 'package:gr8_app/features/discovery/domain/discovery.dart';

import '../../support/brand_review.dart';
import '../auth/support/test_identity.dart';
import '../communication/activity_fixture.dart';
import '../library/support/review_library_source.dart';
import 'support/review_source.dart';

const _capture = bool.fromEnvironment('GR8_CAPTURE_DISCOVERY');
const _surface = Key('discovery-review-surface');

Future<void> _prepareFonts(WidgetTester tester) =>
    prepareReviewFonts(tester, capture: _capture);

Future<void> _save(WidgetTester tester, String name) => saveReview(
  tester,
  name,
  capture: _capture,
  surface: _surface,
  directoryName: 'discovery-review',
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _search(WidgetTester tester, String term) async {
  await tester.enterText(find.byKey(const Key('discovery-query')), term);
  await _tap(tester, find.byKey(const Key('discovery-submit')));
}

final class _ReviewActivity implements ActivityAccess {
  @override
  Future<ActivitySession> authorize(SessionIdentity identity) async =>
      FixtureActivity(identity);
}

void main() {
  testWidgets(
    'native discovery navigation, filtering, paging and error states',
    (tester) async {
      addTearDown(GetIt.instance.reset);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(
        tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
      );
      addTearDown(
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
      );
      await _prepareFonts(tester);
      tester.view.physicalSize = const Size(390, 844);
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.light;
      final gateway = TestGateway(DateTime.now());
      final source = ReviewDiscoverySource();
      final library = ReviewLibrarySource(completeFirstPage: true);
      configureDependencies(
        identity: IdentityRepository(
          gateway: gateway,
          vault: TestVault(),
          now: () => gateway.now,
        ),
        discovery: source,
        library: library,
        activity: _ReviewActivity(),
      );
      await tester.pumpWidget(
        const RepaintBoundary(key: _surface, child: Gr8App()),
      );
      await tester.pumpAndSettle();
      services<GoRouter>().go('/search');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('identity-address')), findsOneWidget);
      expect(source.requests, isEmpty);

      await tester.enterText(
        find.byKey(const Key('identity-address')),
        '۰۹۱۲۳۴۵۶۷۸۹',
      );
      await _tap(tester, find.byKey(const Key('identity-request')));
      await tester.enterText(find.byKey(const Key('identity-code')), '۱۲۳۴۵۶');
      await _tap(tester, find.byKey(const Key('identity-verify')));
      expect(find.text('یادگیری‌ات را ادامه بده.'), findsOneWidget);
      expect(find.byKey(const Key('gr8-bottom-navigation')), findsOneWidget);
      expect(source.requests, isEmpty);
      expect(find.text('مأموریت‌های امروز'), findsOneWidget);
      expect(find.text('۲۴۰'), findsOneWidget);
      expect(find.text('ثبت یک یادداشت تازه'), findsOneWidget);
      expect(find.text('ادامه دوره'), findsWidgets);
      final resume = find.byKey(const Key('home-resume'));
      expect(resume, findsOneWidget);
      final button = tester.widget<FilledButton>(resume);
      final label = Theme.of(tester.element(resume)).textTheme.labelLarge;
      final style = button.style?.textStyle?.resolve({});
      expect(style?.fontFamily, label?.fontFamily);
      expect(style?.fontFamilyFallback, label?.fontFamilyFallback);
      expect(style?.fontWeight, FontWeight.w700);
      final bottom = find.byKey(const Key('gr8-bottom-navigation'));
      for (final label in ['خانه', 'دوره‌ها', 'یادداشت‌ها', 'چالش‌ها', 'من']) {
        expect(
          find.descendant(of: bottom, matching: find.text(label)),
          findsOneWidget,
        );
      }
      final mark = find.byKey(const Key('home-reference-mark'));
      final art = find.byKey(const Key('home-reference-continue-art'));
      expect(mark, findsNothing);
      expect(tester.getSize(art).height, 132);
      await _save(tester, '01-home-mobile');
      tester.view.physicalSize = const Size(320, 480);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(resume, findsOneWidget);
      tester.view.physicalSize = const Size(479, 844);
      await tester.pumpAndSettle();
      expect(mark, findsNothing);
      tester.view.physicalSize = const Size(480, 844);
      await tester.pumpAndSettle();
      expect(tester.getSize(mark), const Size(84, 84));
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('home-reference-stats')));
      await tester.pumpAndSettle();
      await _save(tester, '13-home-mobile-stats');
      await tester.ensureVisible(find.byKey(const Key('home-reference-rail')));
      await tester.pumpAndSettle();
      await _save(tester, '14-home-mobile-library');
      await tester.ensureVisible(find.byKey(const Key('reference-reward-hud')));
      await tester.pumpAndSettle();

      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('gr8-side-navigation')), findsOneWidget);
      expect(tester.getSize(mark), const Size(112, 112));
      expect(tester.getSize(art).height, 170);
      await _save(tester, '02-home-desktop-light');
      await tester.ensureVisible(
        find.byKey(const Key('home-reference-continue')),
      );
      await tester.pumpAndSettle();
      await _save(tester, '15-home-desktop-continue');
      await tester.ensureVisible(find.byKey(const Key('reference-reward-hud')));
      await tester.pumpAndSettle();
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.dark;
      await tester.pumpAndSettle();
      await _save(tester, '03-home-desktop-dark');
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      await _save(tester, '12-home-mobile-dark');
      await tester.ensureVisible(find.byKey(const Key('home-reference-rail')));
      await tester.pumpAndSettle();
      await _save(tester, '16-home-mobile-dark-library');
      await tester.ensureVisible(find.byKey(const Key('reference-reward-hud')));
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(320, 640);
      tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('home-resume')));
      expect(library.lessonReads.last, lessonRef);
      services<GoRouter>().go('/home');
      await tester.pumpAndSettle();
      expect(find.text('یادگیری‌ات را ادامه بده.'), findsOneWidget);
      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpAndSettle();

      services<GoRouter>().go('/search');
      await tester.pumpAndSettle();
      await _search(tester, 'طراحی');
      await _tap(
        tester,
        find.byKey(const ValueKey('discovery-level-beginner')),
      );
      expect(source.requests.last.term, 'طراحی');
      expect(source.requests.last.level, DiscoveryLevel.beginner);
      await _save(tester, '04-search-desktop');
      await _tap(tester, find.byKey(const Key('discovery-next')));
      expect(find.text('مهارت‌های حل مسئله'), findsOneWidget);
      await _tap(tester, find.text('مهارت‌های حل مسئله'));
      expect(find.text('هدف‌های یادگیری'), findsOneWidget);
      await _save(tester, '10-course-preview');
      await _tap(tester, find.text('دوره‌های مشابه'));
      expect(source.requests.last.mode, DiscoveryMode.related);
      expect(source.requests.last.anchor, 'fixture-4');
      expect(find.text('روش‌های تحلیل مسئله'), findsOneWidget);
      await _save(tester, '11-related');
      await _tap(tester, find.text('بازگشت'));
      await _tap(tester, find.text('بازگشت'));
      await _tap(
        tester,
        find.byKey(const ValueKey('discovery-kind-instructor')),
      );
      expect(source.requests.last.kind, DiscoveryKind.instructor);
      expect(find.text('مدرس نمونه'), findsOneWidget);
      await _search(tester, 'no-match');
      expect(find.text('نتیجه‌ای پیدا نشد'), findsOneWidget);
      source.failNext = true;
      await _search(tester, 'طراحی');
      expect(find.byKey(const Key('discovery-retry')), findsOneWidget);
      await _save(tester, '05-search-error');
      await _tap(tester, find.byKey(const Key('discovery-retry')));
      expect(find.text('مدرس نمونه'), findsOneWidget);

      services<GoRouter>().go('/paths');
      await tester.pumpAndSettle();
      expect(find.text('از یک موضوع شروع کن'), findsOneWidget);
      await _search(tester, 'طراحی');
      expect(source.requests.last.kind, DiscoveryKind.path);
      expect(find.text('پیش‌نیاز ناتمام'), findsOneWidget);
      expect(find.text('نیاز به خرید'), findsOneWidget);
      final emblem = find.byKey(const Key('reference-track-emblem'));
      final firstNode = find.byKey(
        const ValueKey('reference-track-node-stage-1'),
      );
      final lockedNode = find.byKey(
        const ValueKey('reference-track-node-stage-2'),
      );
      final firstBar = find.byKey(
        const ValueKey('reference-track-bar-stage-1'),
      );
      final connector = find.byKey(const ValueKey('track-connector-stage-1'));
      final lockedAction = find.byKey(const ValueKey('path-stage-stage-2'));
      expect(tester.getSize(emblem), const Size(60, 60));
      expect(tester.getSize(firstNode), const Size(48, 48));
      expect(tester.getSize(lockedNode), const Size(48, 48));
      expect(tester.getSize(firstBar).height, 7);
      expect(tester.getSize(connector), const Size(3, 24));
      expect(
        find.byKey(const ValueKey('track-connector-stage-2')),
        findsNothing,
      );
      expect(tester.widget<OutlinedButton>(lockedAction).onPressed, isNull);
      expect(
        tester
            .getSize(find.byKey(const Key('reference-track-progress')))
            .height,
        7,
      );
      expect(
        tester
            .getSize(find.byKey(const Key('reference-track-next-action')))
            .height,
        44,
      );
      await _save(tester, '06-paths-desktop');
      await tester.ensureVisible(lockedAction);
      await tester.pumpAndSettle();
      await _save(tester, '21-paths-desktop-stages');
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.dark;
      await tester.pumpAndSettle();
      await _save(tester, '22-paths-desktop-stages-dark');
      await tester.ensureVisible(emblem);
      await tester.pumpAndSettle();
      await _save(tester, '23-paths-desktop-dark');
      await _tap(tester, find.byKey(const ValueKey('path-fixture-path-2')));
      expect(
        find.text('ترتیب مراحل این مسیر هنوز از کاتالوگ دریافت نشده است.'),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(const ValueKey('path-fixture-path')));
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      await _save(tester, '07-paths-mobile');
      await tester.ensureVisible(lockedAction);
      await tester.pumpAndSettle();
      await _save(tester, '24-paths-mobile-stages-dark');
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.light;
      await tester.pumpAndSettle();
      await _save(tester, '25-paths-mobile-stages-light');
      await tester.ensureVisible(emblem);
      await tester.pumpAndSettle();
      await _save(tester, '26-paths-mobile-light');
      tester.view.physicalSize = const Size(359, 844);
      await tester.pumpAndSettle();
      expect(tester.getSize(emblem), const Size(44, 44));
      tester.view.physicalSize = const Size(360, 844);
      await tester.pumpAndSettle();
      expect(tester.getSize(emblem), const Size(60, 60));
      tester.view.physicalSize = const Size(320, 640);
      tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _save(tester, '27-paths-large-text');
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const ValueKey('path-stage-stage-1')));
      expect(find.text('هدف‌های یادگیری'), findsOneWidget);
      await _tap(tester, find.text('بازگشت'));

      services<GoRouter>().go('/recommendations');
      await tester.pumpAndSettle();
      await _search(tester, 'محصول');
      expect(source.requests.last.mode, DiscoveryMode.recommendations);
      await _save(tester, '08-recommendations-mobile');

      tester.view.physicalSize = const Size(320, 640);
      tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _save(tester, '09-large-text');
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();

      services<GoRouter>().go('/account');
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('identity-logout')));
      expect(find.byKey(const Key('identity-address')), findsOneWidget);
      services<GoRouter>().go('/paths');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('identity-address')), findsOneWidget);
    },
  );
}
