import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/design_system/layouts/adaptive_layout.dart';

void main() {
  test('width boundaries are deterministic', () {
    expect(LayoutWidth.fromWidth(639), LayoutWidth.compact);
    expect(LayoutWidth.fromWidth(640), LayoutWidth.medium);
    expect(LayoutWidth.fromWidth(1023), LayoutWidth.medium);
    expect(LayoutWidth.fromWidth(1024), LayoutWidth.expanded);
  });

  testWidgets('respects local constraints rather than the window', (
    tester,
  ) async {
    Future<void> resize(double width) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: width,
              child: AdaptiveLayout(
                builder: (context, layout) => Text(layout.name),
              ),
            ),
          ),
        ),
      );
    }

    await resize(320);
    expect(find.text('compact'), findsOneWidget);
    await resize(700);
    expect(find.text('medium'), findsOneWidget);
  });
}
