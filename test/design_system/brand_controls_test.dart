import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/design_system/theme/app_theme.dart';
import 'package:gr8_app/design_system/tokens/brand_colors.dart';
import 'package:gr8_app/design_system/tokens/brand_metrics.dart';

void main() {
  for (final brightness in Brightness.values) {
    test('shared control tokens in ${brightness.name}', () {
      final theme = buildAppTheme(brightness);
      final scheme = theme.colorScheme;
      expect(theme.textTheme.bodyMedium?.fontSize, 14);
      expect(theme.textTheme.titleLarge?.fontSize, 18);
      final button = theme.filledButtonTheme.style!;
      expect(
        button.minimumSize?.resolve(<WidgetState>{}),
        const Size(0, BrandMetrics.touchTarget),
      );
      expect(button.backgroundColor?.resolve({}), BrandColors.primary);
      expect(button.foregroundColor?.resolve({}), BrandColors.onPrimary);
      final focused = theme.inputDecorationTheme.focusedBorder!;
      expect(focused.borderSide.color, scheme.primary);
      expect(focused.borderSide.width, 2);
      final card = theme.cardTheme.shape! as RoundedRectangleBorder;
      final radius = BorderRadius.circular(BrandMetrics.radiusLarge);
      expect(card.borderRadius, radius);
    });

    testWidgets('narrow RTL ${brightness.name}', (tester) async {
      const cardPadding = EdgeInsets.all(BrandMetrics.spaceMedium);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(brightness),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: Builder(
                  builder: (context) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: const TextScaler.linear(2)),
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Card(
                              child: Padding(
                                padding: cardPadding,
                                child: Text('مسیر یادگیری'),
                              ),
                            ),
                            const TextField(
                              decoration: InputDecoration(labelText: 'ایمیل'),
                            ),
                            FilledButton(
                              onPressed: () {},
                              child: const Text('ادامه'),
                            ),
                            const OutlinedButton(
                              onPressed: null,
                              child: Text('غیرفعال'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final button = find.byType(FilledButton);
      expect(
        tester.getSize(button).height,
        greaterThanOrEqualTo(BrandMetrics.touchTarget),
      );
      expect(find.text('مسیر یادگیری'), findsOneWidget);
    });
  }
}
