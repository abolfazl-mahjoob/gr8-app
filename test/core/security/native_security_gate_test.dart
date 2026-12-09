import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/core/security/native_security_gate.dart';
import 'package:gr8_app/core/security/windows_capture_lease.dart';

void main() {
  testWidgets('Windows entry is blocked until preflight succeeds', (
    tester,
  ) async {
    var allowed = false;
    const content = Text('learner content', textDirection: TextDirection.ltr);
    await tester.pumpWidget(
      NativeSecurityGate(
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
      NativeSecurityGate(
        windows: true,
        check: () async => allowed,
        child: const Text('learner content', textDirection: TextDirection.ltr),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('learner content'), findsOneWidget);
    final state = tester.state(find.byType(NativeSecurityGate));
    final gate = state as WidgetsBindingObserver;
    gate.didChangeAppLifecycleState(AppLifecycleState.hidden);
    gate.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('learner content'), findsOneWidget);
    allowed = false;
    gate.didChangeAppLifecycleState(AppLifecycleState.inactive);
    gate.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('learner content'), findsOneWidget);
    gate.didChangeAppLifecycleState(AppLifecycleState.hidden);
    gate.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('learner content'), findsNothing);
    expect(find.text('تلاش مجدد'), findsOneWidget);
  });

  testWidgets('other platforms bypass the required native gate', (tester) async {
    await tester.pumpWidget(
      NativeSecurityGate(
        windows: false,
        android: false,
        check: () async => throw StateError('unexpected preflight'),
        child: const Text('learner content', textDirection: TextDirection.ltr),
      ),
    );
    expect(find.text('learner content'), findsOneWidget);
  });

  testWidgets('Android native rejection blocks entry and resume', (
    tester,
  ) async {
    const channel = MethodChannel('gr8/content_protection');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var secure = false;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (!secure) throw PlatformException(code: 'capture_unavailable');
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(
      const NativeSecurityGate(
        windows: false,
        android: true,
        child: Text('learner content', textDirection: TextDirection.ltr),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('learner content'), findsNothing);
    secure = true;
    await tester.tap(find.text('تلاش مجدد'));
    await tester.pumpAndSettle();
    expect(find.text('learner content'), findsOneWidget);
    secure = false;
    final state = tester.state(find.byType(NativeSecurityGate));
    final gate = state as WidgetsBindingObserver;
    gate.didChangeAppLifecycleState(AppLifecycleState.hidden);
    gate.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('learner content'), findsNothing);
    expect(calls, ['enable', 'enable', 'enable']);
  });
}
