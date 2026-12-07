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
    var seekCount = 0;
    double? selectedRate;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlayerControls(
            position: const Duration(seconds: 3),
            duration: const Duration(seconds: 8),
            playing: false,
            rate: 1,
            onToggle: () => toggled = true,
            onSeek: (value) {
              sought = value;
              seekCount++;
            },
            onRate: (value) => selectedRate = value,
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
    final slider = find.byKey(const Key('player-seek'));
    final gesture = await tester.startGesture(tester.getCenter(slider));
    await gesture.moveBy(const Offset(15, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();
    expect(seekCount, 2);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(seekCount, 3);
    await tester.tap(find.byTooltip('تنظیمات پخش'));
    await tester.pumpAndSettle();
    expect(find.text('سرعت پخش · 1.0x'), findsOneWidget);
    await tester.tap(find.text('سرعت پخش · 1.0x'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1.5x'));
    await tester.pumpAndSettle();
    expect(selectedRate, 1.5);
  });
}
