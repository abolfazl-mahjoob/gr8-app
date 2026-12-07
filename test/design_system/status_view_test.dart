import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/design_system/components/status_view.dart';

void main() {
  testWidgets('loading presents a readable message', (tester) async {
    const view = StatusView(message: 'Loading', loading: true);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: view)));
    expect(find.text('Loading'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('ready state has no progress indicator', (tester) async {
    const view = StatusView(message: 'Ready');
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: view)));
    expect(find.text('Ready'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
