import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/design_system/components/gr8_brand_mark.dart';
import 'package:gr8_app/design_system/components/gr8_icon.dart';
import 'package:gr8_app/design_system/layouts/gr8_workspace.dart';
import 'package:gr8_app/design_system/theme/app_theme.dart';

void main() {
  testWidgets('navigation geometry follows the reference breakpoints', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var navigations = 0;
    for (final width in [320.0, 639.0, 640.0, 1023.0, 1024.0, 1440.0]) {
      await tester.binding.setSurfaceSize(Size(width, 844));
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Gr8Workspace(
              title: 'فضای یادگیری',
              destinations: [
                Gr8Destination(
                  label: 'من',
                  glyph: Gr8Glyph.user,
                  selected: true,
                  onTap: () => navigations++,
                ),
              ],
              child: const Text('Content'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final bottom = find.byKey(const Key('gr8-bottom-navigation'));
      final side = find.byKey(const Key('gr8-side-navigation'));
      if (width < 640) {
        expect(bottom, findsOneWidget);
        expect(side, findsNothing);
        expect(find.byTooltip('منوی اپ'), findsOneWidget);
      } else {
        expect(bottom, findsNothing);
        expect(side, findsOneWidget);
        expect(tester.getSize(side).width, width < 1024 ? 76 : 230);
        expect(find.byTooltip('منوی اپ'), findsNothing);
        final mark = find.descendant(
          of: side,
          matching: find.byType(Gr8BrandMark),
        );
        expect(tester.widget<Gr8BrandMark>(mark).symbol, width < 1024);
      }
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.text('من'));
    await tester.pumpAndSettle();
    expect(navigations, 1);
  });

  testWidgets('signed-out shell has no protected destination', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Gr8Workspace(
          title: 'ورود به حساب',
          child: Text('Identity'),
        ),
      ),
    );
    expect(find.byKey(const Key('gr8-side-navigation')), findsNothing);
    expect(find.byKey(const Key('gr8-bottom-navigation')), findsNothing);
    expect(find.byTooltip('منوی اپ'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Lucide geometry renders without an icon font', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.dark),
        home: Scaffold(
          body: Wrap(
            children: [for (final glyph in Gr8Glyph.values) Gr8Icon(glyph)],
          ),
        ),
      ),
    );
    expect(find.byType(Gr8Icon), findsNWidgets(Gr8Glyph.values.length));
    expect(tester.takeException(), isNull);
  });
}
