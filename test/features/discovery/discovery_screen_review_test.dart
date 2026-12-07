import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gr8_app/app/app.dart';
import 'package:gr8_app/app/bootstrap/dependencies.dart';
import 'package:gr8_app/design_system/tokens/brand_assets.dart';
import 'package:gr8_app/features/auth/data/identity_repository.dart';
import 'package:gr8_app/features/discovery/domain/discovery.dart';

import '../auth/support/test_identity.dart';
import 'support/review_source.dart';

const _capture = bool.fromEnvironment('GR8_CAPTURE_DISCOVERY');
const _surface = Key('discovery-review-surface');

Future<void> _prepareFonts(WidgetTester tester) async {
  if (!_capture) return;
  await tester.runAsync(() async {
    final path = Platform.environment['GR8_REVIEW_FONT'];
    if (path == null) throw StateError('Missing review font');
    final bytes = ByteData.sublistView(await File(path).readAsBytes());
    for (final family in ['Roboto', 'Ahem']) {
      final loader = FontLoader(family)..addFont(Future.value(bytes));
      await loader.load();
    }
    if (BrandAssets.enabled) {
      for (final entry in const {
        'Dana': ['Dana-Regular.ttf', 'Dana-DemiBold.ttf', 'Dana-Bold.ttf'],
        'Nunito': ['Nunito-Regular.ttf'],
        'Pinar': ['Pinar-Bold.ttf'],
      }.entries) {
        final loader = FontLoader(entry.key);
        for (final name in entry.value) {
          loader.addFont(
            Future.value(
              ByteData.sublistView(
                await File('assets/brand/$name').readAsBytes(),
              ),
            ),
          );
        }
        await loader.load();
      }
      for (final name in [BrandAssets.lightLogo, BrandAssets.darkLogo]) {
        final stream = AssetImage(name).resolve(ImageConfiguration.empty);
        final ready = Completer<void>();
        final listener = ImageStreamListener(
          (frame, synchronousCall) {
            frame.dispose();
            if (!ready.isCompleted) ready.complete();
          },
          onError: (error, stack) {
            if (!ready.isCompleted) ready.completeError(error, stack);
          },
        );
        stream.addListener(listener);
        try {
          await ready.future.timeout(const Duration(seconds: 15));
        } finally {
          stream.removeListener(listener);
        }
      }
    }
  });
}

Future<void> _save(WidgetTester tester, String name) async {
  expect(tester.takeException(), isNull);
  if (!_capture) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_surface),
    );
    final image = await boundary.toImage();
    try {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) throw StateError('No screenshot');
      final directory = Directory('build/discovery-review');
      await directory.create(recursive: true);
      await File(
        '${directory.path}/$name.png',
      ).writeAsBytes(png.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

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

void main() {
  testWidgets(
    'native discovery navigation, filtering, paging and error states',
    (tester) async {
      addTearDown(GetIt.instance.reset);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      addTearDown(
        tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
      );
      addTearDown(
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
      );
      await _prepareFonts(tester);
      await tester.binding.setSurfaceSize(const Size(390, 844));
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.light;
      final gateway = TestGateway(DateTime.now());
      final source = ReviewDiscoverySource();
      configureDependencies(
        identity: IdentityRepository(
          gateway: gateway,
          vault: TestVault(),
          now: () => gateway.now,
        ),
        discovery: source,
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
      expect(source.requests.last.mode, DiscoveryMode.browse);
      await _save(tester, '01-home-mobile');

      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('gr8-side-navigation')), findsOneWidget);
      await _save(tester, '02-home-desktop-light');
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.dark;
      await tester.pumpAndSettle();
      await _save(tester, '03-home-desktop-dark');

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
      await _save(tester, '06-paths-desktop');
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpAndSettle();
      await _save(tester, '07-paths-mobile');

      services<GoRouter>().go('/recommendations');
      await tester.pumpAndSettle();
      await _search(tester, 'محصول');
      expect(source.requests.last.mode, DiscoveryMode.recommendations);
      await _save(tester, '08-recommendations-mobile');

      await tester.binding.setSurfaceSize(const Size(320, 640));
      tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _save(tester, '09-large-text');
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
      await tester.binding.setSurfaceSize(const Size(390, 844));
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
