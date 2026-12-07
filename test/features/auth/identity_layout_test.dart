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
    for (final size in [const Size(320, 640), const Size(1440, 900)]) {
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
      expect(find.byKey(const Key('identity-brand-signature')), findsOneWidget);
      final card = find.byKey(const Key('identity-form-card'));
      expect(tester.getSize(card).width, size.width >= 1024 ? 1040 : 296);
      expect(
        tester.getSize(find.byType(AppBar)).height,
        size.width >= 1024 ? 72 : 64,
      );
      expect(tester.takeException(), isNull);
    }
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
