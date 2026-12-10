import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/player/domain/adaptive_quality.dart';
import 'package:gr8_app/features/player/domain/video_playback.dart';

void main() {
  const policy = AdaptiveQualityPolicy();
  const renditions = [
    PlaybackRendition(id: 0, bitrate: 400000),
    PlaybackRendition(id: 1, bitrate: 800000),
    PlaybackRendition(id: 2, bitrate: 1600000),
  ];

  int? choose({
    int current = 1,
    double? bandwidth = 5000000,
    int buffered = 20,
    int elapsed = 30,
    int samples = 3,
    bool playing = true,
    bool buffering = false,
    int position = 30,
    double rate = 1,
  }) => policy.choose(
    renditions: renditions,
    current: current,
    frame: PlaybackFrame(
      position: Duration(seconds: position),
      duration: const Duration(minutes: 2),
      buffer: Duration(seconds: position + buffered),
      playing: playing,
      buffering: buffering,
      rate: rate,
    ),
    bitsPerSecond: bandwidth,
    samples: samples,
    sinceSwitch: Duration(seconds: elapsed),
  );

  test('upgrades one rung only with margin, buffer and cooldown', () {
    expect(choose(current: 0), 1);
    expect(choose(), 2);
    expect(choose(elapsed: 19), isNull);
    expect(choose(buffered: 11), isNull);
    expect(choose(bandwidth: 2000000), isNull);
    expect(choose(rate: 2), isNull);
  });

  test('downgrades promptly when low buffer and bandwidth agree', () {
    expect(choose(current: 2, bandwidth: 600000, buffered: 3), 0);
    expect(choose(bandwidth: 650000, buffering: true), 0);
    expect(choose(bandwidth: 650000, buffered: 3, elapsed: 7), isNull);
    expect(choose(bandwidth: 650000, buffered: 20), isNull);
    expect(choose(current: 0, bandwidth: 100000, buffered: 0), isNull);
  });

  test('faster playback requires real-time buffer headroom', () {
    expect(choose(rate: 2, bandwidth: 6000000, buffered: 20), isNull);
    expect(choose(rate: 2, bandwidth: 6000000, buffered: 24), 2);
    expect(choose(current: 2, rate: 2, bandwidth: 1200000, buffered: 12), 0);
  });

  test('upshift requires enough remaining real playback time', () {
    expect(choose(position: 101, buffered: 60), isNull);
    expect(choose(position: 90, buffered: 60, rate: 2), isNull);
    expect(
      choose(position: 80, buffered: 60, rate: 2, bandwidth: 6000000),
      2,
    );
  });

  test('does not switch with stale samples, pause or near completion', () {
    expect(choose(bandwidth: null), isNull);
    expect(choose(samples: 2), isNull);
    expect(choose(playing: false), isNull);
    expect(choose(position: 110), isNull);
    expect(choose(position: -1), isNull);
    expect(choose(rate: double.nan), isNull);
    expect(choose(rate: 3), isNull);
  });
}
