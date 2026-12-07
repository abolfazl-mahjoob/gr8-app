import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:gr8_app/design_system/theme/app_theme.dart';
import 'package:gr8_app/features/auth/presentation/identity_layout.dart';

void main() {
  testWidgets('identity layout adapts to narrow and expanded surfaces', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final size in [
      const Size(320, 640),
      const Size(1024, 768),
      const Size(1440, 900),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          locale: const Locale('fa'),
          supportedLocales: const [Locale('fa')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const IdentityLayout(child: Text('Form')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Form'), findsOneWidget);
      final card = find.byKey(const Key('identity-form-card'));
      expect(tester.getSize(card).width, size.width >= 1024 ? 424 : 296);
      expect(find.byType(AppBar), findsNothing);
      expect(find.byKey(const Key('identity-header')), findsOneWidget);
      expect(find.byKey(const Key('identity-logo')), findsOneWidget);
      expect(find.byKey(const Key('identity-footer')), findsOneWidget);
      expect(find.byKey(const Key('gr8-bottom-navigation')), findsNothing);
      final group = find.byKey(const Key('identity-content-group'));
      final panel = find.byKey(const Key('identity-desktop-brand-panel'));
      expect(panel, size.width >= 1024 ? findsOneWidget : findsNothing);
      final center = tester.getCenter(group);
      expect(center.dx, closeTo(size.width / 2, 0.01));
      // Short viewports may scroll when the intrinsic content does not fit.
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      expect(
        center.dy,
        closeTo(size.height / 2, scroll.position.maxScrollExtent / 2 + 0.01),
      );
      if (size.width >= 1024) {
        expect(tester.getSize(panel).width, 440);
        expect(tester.getSize(panel).height, tester.getSize(card).height);
        expect(
          tester.getRect(card).left,
          closeTo(tester.getRect(panel).right, 0.01),
        );
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('expanded large text omits editorial panel', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(2)),
            child: const IdentityLayout(child: Text('Form')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('identity-desktop-brand-panel')), findsNothing);
    expect(find.text('Form'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark RTL layout supports large text and status notices', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.dark),
        locale: const Locale('fa'),
        supportedLocales: const [Locale('fa')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(2)),
            child: const Directionality(
              textDirection: TextDirection.rtl,
              child: IdentityLayout(
                child: IdentityNotice(
                  message: 'Secure storage is unavailable. Access is locked.',
                  isError: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(IdentityNotice), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
