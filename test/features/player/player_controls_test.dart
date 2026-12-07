import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/player/presentation/player_controls.dart';

void main() {
  testWidgets('compact deck is usable and seek clamps to content', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Duration? sought;
    var toggled = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlayerControls(
            position: const Duration(seconds: 3),
            duration: const Duration(seconds: 8),
            playing: false,
            rate: 1,
            onToggle: () => toggled = true,
            onSeek: (value) => sought = value,
            onRate: (_) {},
            onFocus: () {},
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('۱۰ ثانیه عقب'));
    expect(sought, Duration.zero);
    await tester.tap(find.byTooltip('۱۰ ثانیه جلو'));
    expect(sought, const Duration(seconds: 8));
    await tester.tap(find.byTooltip('پخش'));
    expect(toggled, isTrue);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('تنظیمات پخش'));
    await tester.pumpAndSettle();
    expect(find.text('سرعت پخش · 1.0x'), findsOneWidget);
  });
}
