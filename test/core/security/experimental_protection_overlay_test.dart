import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/core/security/experimental_protection_overlay.dart';
import 'package:gr8_app/core/security/invisible_forensic_watermark.dart';
import 'package:gr8_app/core/security/optical_protection.dart';

void main() {
  const marker = '0123456789abcdef0123456789abcdef';

  test('optical glyph uses a different balanced spatial carrier', () {
    const tile = OpticalProtectionTile();
    expect(tile.sample(0, 32), 2);
    expect(tile.sample(1, 32), 1);
    // First occupied glyph cell, G at column eight, row four.
    expect(tile.sample(64, 32), 2);
    expect(tile.sample(65, 32), 2);
    expect(tile.sample(64, 33), 1);
    for (var y = 0; y < tile.height; y += 8) {
      for (var x = 0; x < tile.width; x += 8) {
        var light = 0;
        for (var dy = 0; dy < 8; dy++) {
          for (var dx = 0; dx < 8; dx++) {
            if (tile.sample(x + dx, y + dy) == 2) light++;
          }
        }
        expect(light, 32);
      }
    }
  });

  test('forensic carrier is sparse, balanced and marker dependent', () {
    final tile = InvisibleForensicTile(marker);
    final other = InvisibleForensicTile('ffffffffffffffffffffffffffffffff');
    final decoded = List<int>.filled(128, -1);
    var differences = 0;
    for (var cell = 0; cell < 256; cell++) {
      final x = (cell % 16) * 16;
      final y = (cell ~/ 16) * 16;
      final a = tile.sample(x + 7, y + 7);
      final b = tile.sample(x + 8, y + 7);
      expect(a + b, 3);
      expect(tile.sample(x, y), 0);
      if (a != other.sample(x + 7, y + 7)) differences++;
      final index = (cell * 53 + 19) % 128;
      final bit = a == 2 ? 1 : 0;
      if (decoded[index] != -1) expect(decoded[index], bit);
      decoded[index] = bit;
    }
    final bits = marker
        .split('')
        .map(
          (digit) =>
              int.parse(digit, radix: 16).toRadixString(2).padLeft(4, '0'),
        );
    expect(decoded.join(), bits.join());
    expect(differences, greaterThan(0));
    expect(() => InvisibleForensicTile('invalid'), throwsArgumentError);
  });

  testWidgets('layers can be mounted and removed independently', (
    tester,
  ) async {
    Future<void> mount(bool optical, String? token) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(devicePixelRatio: 2),
          child: Center(
            child: SizedBox(
              width: 400,
              height: 300,
              child: ExperimentalProtectionOverlay(
                optical: optical,
                markerHex: token,
              ),
            ),
          ),
        ),
      ),
    );
    await mount(false, null);
    expect(find.byType(RawImage), findsNothing);
    await mount(true, null);
    expect(find.byType(OpticalProtectionLayer), findsOneWidget);
    expect(find.byType(InvisibleForensicWatermarkLayer), findsNothing);
    await mount(true, marker);
    expect(find.byType(RawImage), findsNWidgets(2));
    final optical = tester.widget<RawImage>(find.byType(RawImage).first).image;
    await mount(true, 'ffffffffffffffffffffffffffffffff');
    expect(
      tester.widget<RawImage>(find.byType(RawImage).first).image,
      same(optical),
    );
    await mount(false, marker);
    expect(find.byType(OpticalProtectionLayer), findsNothing);
    expect(find.byType(InvisibleForensicWatermarkLayer), findsOneWidget);
    await mount(false, null);
    expect(find.byType(RawImage), findsNothing);
  });
}
