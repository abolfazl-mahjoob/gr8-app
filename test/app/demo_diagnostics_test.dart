import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/demo_diagnostics.dart';

void main() {
  testWidgets('demo error surface is readable without app providers', (
    tester,
  ) async {
    await tester.pumpWidget(
      const DemoErrorSurface(
        exceptionType: 'StateError',
        logPath: 'local-diagnostics.log',
      ),
    );
    expect(find.textContaining('GR8 DEMO — UI ERROR'), findsOneWidget);
    expect(find.textContaining('StateError'), findsOneWidget);
    expect(find.textContaining('local-diagnostics.log'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
