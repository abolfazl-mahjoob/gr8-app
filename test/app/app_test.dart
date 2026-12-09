import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gr8_app/app/app.dart';
import 'package:gr8_app/app/bootstrap/dependencies.dart';
import 'package:gr8_app/design_system/components/gr8_icon.dart';
import 'package:gr8_app/design_system/theme/brand_theme_control.dart';
import 'package:gr8_app/features/auth/data/identity_repository.dart';
import 'package:gr8_app/features/auth/presentation/identity_bloc.dart';

import '../features/auth/support/test_identity.dart';

void main() {
  testWidgets('application fails closed without an explicit API origin', (
    tester,
  ) async {
    configureDependencies();
    addTearDown(GetIt.instance.reset);
    await tester.pumpWidget(const Gr8App());
    await tester.pumpAndSettle();
    expect(find.text('GR8 — API not configured'), findsOneWidget);
    services<GoRouter>().go('/devices');
    await tester.pumpAndSettle();
    expect(find.text('GR8 — API not configured'), findsOneWidget);
  });

  testWidgets('OTP flow, guarded devices route and logout', (tester) async {
    final gateway = TestGateway(DateTime.now());
    final vault = TestVault();
    configureDependencies(
      identity: IdentityRepository(
        gateway: gateway,
        vault: vault,
        now: () => gateway.now,
      ),
    );
    addTearDown(GetIt.instance.reset);
    await tester.pumpWidget(const Gr8App());
    await tester.pumpAndSettle();
    services<GoRouter>().go('/devices');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('identity-address')), findsOneWidget);
    await tester.ensureVisible(find.text('ورود با ایمیل'));
    await tester.tap(find.text('ورود با ایمیل'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('identity-address')),
      'learner@example.invalid',
    );
    expect(find.byType(AppBar), findsNothing);
    final toggle = find.byTooltip('تغییر پوسته');
    expect(toggle, findsOneWidget);
    final brightness = Theme.of(tester.element(toggle)).brightness;
    final glyph = find.descendant(of: toggle, matching: find.byType(Gr8Icon));
    expect(
      tester.widget<Gr8Icon>(glyph).glyph,
      BrandThemeControl.toggleGlyph(brightness),
    );
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(toggle)).brightness, isNot(brightness));
    expect(
      tester.widget<Gr8Icon>(glyph).glyph,
      brightness == Brightness.dark ? Gr8Glyph.moon : Gr8Glyph.sun,
    );
    final field = tester.widget<TextField>(
      find.byKey(const Key('identity-address')),
    );
    expect(field.controller?.text, 'learner@example.invalid');
    await tester.ensureVisible(find.byKey(const Key('identity-request')));
    await tester.tap(find.byKey(const Key('identity-request')));
    await tester.pumpAndSettle();
    final verify = find.byKey(const Key('identity-verify'));
    expect(tester.widget<FilledButton>(verify).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('identity-code')), '۱۲۳۴۵۶');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(verify).onPressed, isNotNull);
    await tester.ensureVisible(find.byKey(const Key('identity-verify')));
    await tester.tap(find.byKey(const Key('identity-verify')));
    await tester.pumpAndSettle();
    expect(find.text('فضای شخصی من'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('فضای شخصی من'), findsOneWidget);
    expect(tester.takeException(), isNull);
    services<GoRouter>().go('/activity');
    await tester.pumpAndSettle();
    expect(find.text('فضای شخصی من'), findsOneWidget);
    // Unpublished Discovery must not replace the working P02 account.
    expect(find.text('پیشنهادها'), findsNothing);
    services<GoRouter>().go('/search');
    await tester.pumpAndSettle();
    expect(find.text('فضای شخصی من'), findsOneWidget);
    expect(find.byKey(const Key('discovery-query')), findsNothing);
    services<GoRouter>().go('/library');
    await tester.pumpAndSettle();
    expect(find.text('فضای شخصی من'), findsOneWidget);
    expect(find.byKey(const Key('library-query')), findsNothing);
    expect(vault.token, isNotNull);
    expect(gateway.submittedCode, '123456');
    services<GoRouter>().go('/settings');
    await tester.pumpAndSettle();
    expect(find.text('پوسته برنامه'), findsOneWidget);
    final dark = find.byKey(const ValueKey(ThemeMode.dark));
    await tester.ensureVisible(dark);
    await tester.tap(dark);
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(dark)).brightness, Brightness.dark);
    services<GoRouter>().go('/account');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('identity-devices')));
    await tester.pumpAndSettle();
    expect(find.text('دستگاه‌ها و نشست‌ها'), findsOneWidget);
    services<GoRouter>().go('/account');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('identity-logout')));
    await tester.tap(find.byKey(const Key('identity-logout')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('identity-address')), findsOneWidget);
    expect(vault.token, isNull);
  });

  testWidgets(
    'focus is inert and foreground validation keeps the valid route',
    (tester) async {
      final gateway = TestGateway(DateTime.now());
      final vault = TestVault()..token = List.filled(43, 'a').join();
      configureDependencies(
        identity: IdentityRepository(
          gateway: gateway,
          vault: vault,
          now: () => gateway.now,
        ),
      );
      addTearDown(GetIt.instance.reset);
      await tester.pumpWidget(const Gr8App());
      await tester.pumpAndSettle();
      services<GoRouter>().go('/devices');
      await tester.pumpAndSettle();
      expect(find.text('دستگاه‌ها و نشست‌ها'), findsOneWidget);

      final checks = gateway.currentChecks;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(gateway.currentChecks, checks);
      expect(find.text('دستگاه‌ها و نشست‌ها'), findsOneWidget);

      final barrier = Completer<void>();
      gateway.currentBarrier = barrier;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(gateway.currentChecks, checks + 1);
      expect(services<IdentityBloc>().state.stage, IdentityStage.signedIn);
      expect(find.text('دستگاه‌ها و نشست‌ها'), findsOneWidget);
      expect(find.byKey(const Key('identity-address')), findsNothing);
      gateway.currentBarrier = null;
      barrier.complete();
      await tester.pumpAndSettle();
      expect(find.text('دستگاه‌ها و نشست‌ها'), findsOneWidget);

      gateway.denyCurrent = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('identity-address')), findsOneWidget);
      expect(vault.token, isNull);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant(TargetPlatform.values.toSet()),
  );
}
