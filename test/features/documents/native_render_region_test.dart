import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/documents/data/page_image.dart';
import 'package:gr8_app/features/documents/domain/document.dart';

void main() {
  test('high zoom renders only a bounded visible region', () {
    final region = planNativeRegion(
      visible: PageBox(0.25, 0.25, 0.5, 0.5),
      aspect: 612 / 792,
      requestedWidth: 12000,
    );
    expect(region.width, lessThanOrEqualTo(2048));
    expect(region.height, lessThanOrEqualTo(2048));
    expect(region.fullWidth, greaterThan(region.width));
    expect(region.box.left, lessThanOrEqualTo(0.25));
    expect(region.box.right, greaterThanOrEqualTo(0.5));
  });

  test('invalid region is rejected before native allocation', () {
    expect(
      () => NativeRenderRegion(
        fullWidth: 6000,
        fullHeight: 8000,
        x: 5900,
        y: 0,
        width: 500,
        height: 500,
      ),
      throwsA(isA<DocumentFailure>()),
    );
  });
}
