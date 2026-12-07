import 'dart:async';
import 'dart:convert';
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
import 'package:gr8_app/features/auth/domain/identity.dart';

import 'support/test_identity.dart';

const _capture = bool.fromEnvironment('GR8_CAPTURE_IDENTITY');
const _surface = Key('identity-review-surface');

Future<void> _primeBrandImages(WidgetTester tester) async {
  if (!BrandAssets.enabled) return;
  await tester.runAsync(() async {
    for (final name in [
      BrandAssets.lightLogo,
      BrandAssets.darkLogo,
      BrandAssets.icon,
    ]) {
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
  });
}

void _expectBrandLogo(WidgetTester tester) {
  if (!BrandAssets.enabled) return;
  final image = find.descendant(
    of: find.byKey(const Key('identity-logo')),
    matching: find.byType(RawImage),
  );
  expect(image, findsOneWidget);
  expect(tester.widget<RawImage>(image).image, isNotNull);
}

Future<void> _captureScreen(WidgetTester tester, String name) async {
  if (!_capture) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_surface),
    );
    final image = await boundary.toImage();
    try {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) throw StateError('Cannot capture identity review');
      final bytes = png.buffer.asUint8List();
      final directory = Directory('build/identity-review');
      await directory.create(recursive: true);
      await File('${directory.path}/$name.png').writeAsBytes(bytes);
      if (name == '01-mobile-login' || name == '04-desktop-dark') {
        final preview = base64Encode(bytes);
        for (var start = 0; start < preview.length; start += 6000) {
          final end = (start + 6000).clamp(0, preview.length);
          stdout.writeln(
            'GR8_REVIEW $name $start ${preview.substring(start, end)}',
          );
        }
        await stdout.flush();
      }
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

void main() {
  test('localized phone input preserves international format', () {
    final intent = AuthIntent(
      channel: ContactChannel.sms,
      address: '+۹۸ (۹۱۲) ۳۴۵-۶۷۸۹',
      purpose: AuthPurpose.register,
    );
    expect(intent.address, '+989123456789');
    expect(normalizeIdentityDigits('۱۲٣٤۵۶'), '123456');
    expect(
      () => AuthIntent(
        channel: ContactChannel.sms,
        address: '۰۹۱۲۳۴۵۶۷۸۹',
        purpose: AuthPurpose.login,
      ),
      throwsA(isA<IdentityFailure>()),
    );
  });

  testWidgets('actual Persian screens: purposes, OTP and device revocation', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
    );
    addTearDown(
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
    );
    addTearDown(GetIt.instance.reset);
    if (_capture) {
      await tester.runAsync(() async {
        // Test-only system font. No font files are copied or published.
        final fontPath = Platform.environment['GR8_REVIEW_FONT'];
        if (fontPath == null) throw StateError('Missing review font');
        final data = ByteData.sublistView(await File(fontPath).readAsBytes());
        for (final family in ['Roboto', 'Ahem']) {
          final loader = FontLoader(family)
            ..addFont(Future<ByteData>.value(data));
          await loader.load();
        }
        final iconsPath = Platform.environment['GR8_REVIEW_ICONS'];
        if (iconsPath == null) throw StateError('Missing review icons');
        final icons = ByteData.sublistView(await File(iconsPath).readAsBytes());
        final loader = FontLoader('MaterialIcons')
          ..addFont(Future<ByteData>.value(icons));
        await loader.load();
      });
    }
    await _primeBrandImages(tester);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.light;
    final gateway = TestGateway(DateTime.now());
    gateway.listedSessions = DeviceSessions(
      sessions: [
        DeviceSession(
          sessionId: 'session',
          deviceId: 'device',
          label: 'GR8 · android',
          createdAt: gateway.now,
          expiresAt: gateway.identity.expiresAt,
          current: true,
        ),
        DeviceSession(
          sessionId: 'other-session',
          deviceId: 'other-device',
          label: 'GR8 · desktop',
          createdAt: gateway.now,
          expiresAt: gateway.identity.expiresAt,
          current: false,
        ),
      ],
      truncated: false,
    );
    configureDependencies(
      identity: IdentityRepository(
        gateway: gateway,
        vault: TestVault(),
        now: () => gateway.now,
      ),
    );
    await tester.pumpWidget(
      const RepaintBoundary(key: _surface, child: Gr8App()),
    );
    await tester.pumpAndSettle();
    final address = find.byKey(const Key('identity-address'));
    final request = find.byKey(const Key('identity-request'));
    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('identity-form-card'))),
      ),
      TextDirection.rtl,
    );
    expect(Directionality.of(tester.element(address)), TextDirection.ltr);
    expect(tester.takeException(), isNull);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byKey(const Key('identity-logo')), findsOneWidget);
    expect(find.byKey(const Key('identity-footer')), findsOneWidget);
    expect(find.byKey(const Key('identity-home')), findsOneWidget);
    expect(find.byKey(const Key('gr8-bottom-navigation')), findsNothing);
    expect(find.byKey(const Key('gr8-side-navigation')), findsNothing);
    _expectBrandLogo(tester);
    await _captureScreen(tester, '01-mobile-login');

    await _tap(tester, find.text('ثبت‌نام'));
    expect(find.text('ثبت‌نام در GR8 Academy'), findsOneWidget);
    await _captureScreen(tester, '02-register');
    await tester.enterText(address, '۰۹۱۲۳۴۵۶۷۸۹');
    await _tap(tester, request);
    expect(gateway.requestedIntent?.purpose, AuthPurpose.register);
    expect(gateway.requestedIntent?.address, '+989123456789');
    final resend = find.byKey(const Key('identity-resend'));
    expect(tester.widget<TextButton>(resend).onPressed, isNull);
    for (var index = 0; index < 6; index++) {
      expect(find.byKey(ValueKey('identity-otp-cell-$index')), findsOneWidget);
    }
    await _captureScreen(tester, '03-otp');
    await _tap(tester, find.text('ویرایش اطلاعات'));
    await _tap(tester, find.text('ورود'));

    await tester.binding.setSurfaceSize(const Size(1280, 800));
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.dark;
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byKey(const Key('identity-form-card'))).width,
      424,
    );
    expect(
      find.byKey(const Key('identity-desktop-brand-panel')),
      findsOneWidget,
    );
    _expectBrandLogo(tester);
    await _captureScreen(tester, '04-desktop-dark');
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.light;
    await tester.pumpAndSettle();
    _expectBrandLogo(tester);
    await _captureScreen(tester, '09-desktop-light');
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.dark;
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(320, 640));
    tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _captureScreen(tester, '07-compact-large-text');
    tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    await tester.pumpAndSettle();

    await _tap(tester, find.text('بازیابی حساب'));
    await tester.enterText(address, '+989123456789');
    await _tap(tester, request);
    expect(gateway.requestedIntent?.purpose, AuthPurpose.recover);
    await tester.enterText(find.byKey(const Key('identity-code')), '١٢٣٤٥٦');
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('identity-verify')));
    expect(gateway.submittedCode, '123456');
    expect(find.text('یادگیری‌ات را ادامه بده.'), findsOneWidget);
    services<GoRouter>().go('/account');
    await tester.pumpAndSettle();
    expect(find.text('فضای شخصی من'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gr8-bottom-navigation')), findsOneWidget);
    await _captureScreen(tester, '05-account');
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gr8-side-navigation')), findsOneWidget);
    await _captureScreen(tester, '08-desktop-account');
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('identity-devices')));
    expect(find.textContaining('نشست فعلی'), findsOneWidget);
    expect(find.textContaining('نشست دیگر'), findsOneWidget);
    await _captureScreen(tester, '06-devices');
    await _tap(tester, find.byTooltip('پایان دسترسی'));
    await _tap(tester, find.text('خروج از دستگاه'));
    await _tap(tester, find.text('انصراف'));
    expect(gateway.revoked, isNull);
    await _tap(tester, find.byTooltip('پایان دسترسی'));
    await _tap(tester, find.text('خروج از دستگاه'));
    await _tap(tester, find.text('ادامه'));
    expect(gateway.revoked, RevocationMode.device);
    expect(gateway.revokedTarget, 'other-device');
    expect(tester.takeException(), isNull);
    services<GoRouter>().go('/account');
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
