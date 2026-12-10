import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/core/security/invisible_forensic_watermark.dart';
import 'package:gr8_app/core/security/static_protection_texture.dart';
import 'package:gr8_app/core/security/visual_protection_lab.dart';

void main() {
  test('all static patterns balance light and dark at each pixel scale', () {
    for (final pattern in LabPattern.values) {
      for (var pixel = 1; pixel <= 4; pixel++) {
        final tile = LabOpticalTile(pattern, pixel, 26);
        var light = 0;
        for (var y = 0; y < tile.height; y++) {
          for (var x = 0; x < tile.width; x++) {
            if (tile.sample(x, y) == 2) light++;
          }
        }
        expect(light * 2, tile.width * tile.height);
        expect(tile.alpha, 26);
      }
    }
  });

  test('baseline, bounded settings and exact original preset', () {
    final controller = VisualProtectionLabController();
    addTearDown(controller.dispose);
    expect(controller.value.optical, isFalse);
    expect(controller.value.forensic, isFalse);
    controller.update(strength: 99, pixel: 99, slide: true);
    expect(controller.value.strength, 10);
    expect(controller.value.pixel, 4);
    controller.original();
    expect(controller.value.optical, isTrue);
    expect(controller.value.forensic, isTrue);
    expect((controller.value.strength * 255 / 100).round(), 4);
    controller.baseline();
    expect(controller.value.optical, isFalse);
    expect(controller.value.forensic, isFalse);
    expect(controller.value.slide, isTrue);
  });

  testWidgets('layers update live without remounting unchanged texture', (
    tester,
  ) async {
    final controller = VisualProtectionLabController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VisualProtectionLabSurface(controller: controller),
        ),
      ),
    );
    expect(find.byType(StaticProtectionSurface), findsNothing);
    controller.update(optical: true, strength: 5);
    await tester.pump();
    final raw = find.byType(RawImage);
    final image = tester.widget<RawImage>(raw).image;
    controller.update(forensic: true);
    await tester.pump();
    expect(find.byType(InvisibleForensicWatermarkLayer), findsOneWidget);
    expect(tester.widget<RawImage>(raw.first).image, same(image));
    controller.update(strength: 8);
    await tester.pump();
    expect(tester.widget<RawImage>(raw.first).image, isNot(same(image)));
    controller.baseline();
    await tester.pump();
    expect(raw, findsNothing);
  });

  testWidgets('panel closes without clearing the selected settings', (
    tester,
  ) async {
    final controller = VisualProtectionLabController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VisualProtectionLabControls(
            controller: controller,
            maxWidth: 300,
            maxHeight: 180,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('visual-lab-open')));
    await tester.pumpAndSettle();
    controller.update(optical: true, strength: 8);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('visual-lab-close')));
    await tester.pumpAndSettle();
    expect(controller.value.optical, isTrue);
    expect(controller.value.strength, 8);
    expect(find.byKey(const Key('visual-lab-open')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
