import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/core/performance/frame_probe.dart';

void main() {
  test('frame percentiles use nearest rank and retain outliers', () {
    final frames = List<int>.generate(100, (index) => (index + 1) * 100);
    expect(framePercentileMicros(frames.reversed, .5), 5000);
    expect(framePercentileMicros(frames, .95), 9500);
    expect(framePercentileMicros(frames, .99), 9900);
    expect(framePercentileMicros([], .95), 0);
  });
}
