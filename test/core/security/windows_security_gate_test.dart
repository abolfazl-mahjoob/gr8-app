import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/core/security/windows_capture_lease.dart';
import 'package:gr8_app/core/security/windows_security_gate.dart';

void main() {
  testWidgets('Windows entry is blocked until preflight succeeds', (
    tester,
  ) async {
    var allowed = false;
    const content = Text('learner content', textDirection: TextDirection.ltr);
    await tester.pumpWidget(
      WindowsSecurityGate(
        windows: true,
        check: () async => allowed,
        child: content,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('learner content'), findsNothing);
    expect(find.text('تلاش مجدد'), findsOneWidget);
    allowed = true;
    await tester.tap(find.text('تلاش مجدد'));
    await tester.pumpAndSettle();
    expect(find.text('learner content'), findsOneWidget);

    WindowsCaptureLease.securityFailures.value++;
    await tester.pumpAndSettle();
    expect(find.text('learner content'), findsNothing);
    expect(find.text('تلاش مجدد'), findsOneWidget);
  });

  testWidgets('resume rechecks protection without replacing valid content', (
    tester,
  ) async {
    var allowed = true;
    await tester.pumpWidget(
      WindowsSecurityGate(
        windows: true,
        check: () async => allowed,
        child: const Text('learner content', textDirection: TextDirection.ltr),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('learner content'), findsOneWidget);
    final gate =
        tester.state(find.byType(WindowsSecurityGate))
            as WidgetsBindingObserver;
    gate.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('learner content'), findsOneWidget);
    allowed = false;
    gate.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('learner content'), findsNothing);
    expect(find.text('تلاش مجدد'), findsOneWidget);
  });

  testWidgets('other platforms bypass the Windows gate', (tester) async {
    await tester.pumpWidget(
      WindowsSecurityGate(
        windows: false,
        check: () async => throw StateError('unexpected preflight'),
        child: const Text('learner content', textDirection: TextDirection.ltr),
      ),
    );
    expect(find.text('learner content'), findsOneWidget);
  });
}
