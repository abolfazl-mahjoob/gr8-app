import 'dart:ui' show FrameTiming;

import 'package:flutter/foundation.dart' show debugPrint, kProfileMode;
import 'package:flutter/widgets.dart' show WidgetsBinding;

/// Aggregate a fixed batch of frame durations. No identifiers, route names,
/// credentials, media data, or network telemetry are collected.
int framePercentileMicros(Iterable<int> values, double percentile) {
  final sorted = values.toList()..sort();
  if (sorted.isEmpty) return 0;
  final index = (percentile * sorted.length).ceil().clamp(1, sorted.length);
  return sorted[index.toInt() - 1];
}

/// Explicit profile-only instrumentation. Nothing is enabled in release or
/// debug builds, and memory use is bounded to one 120-frame batch.
void installFrameProbe(Stopwatch startup) {
  if (!kProfileMode || !const bool.fromEnvironment('GR8_PROFILE_TIMINGS')) {
    return;
  }
  final binding = WidgetsBinding.instance;
  final frames = <FrameTiming>[];
  binding.addTimingsCallback((timings) {
    for (final timing in timings) {
      frames.add(timing);
      if (frames.length < 120) continue;
      String stats(Duration Function(FrameTiming) select) {
        final values = frames.map((frame) => select(frame).inMicroseconds);
        return '${framePercentileMicros(values, .5)}/'
            '${framePercentileMicros(values, .95)}/'
            '${framePercentileMicros(values, .99)}';
      }

      debugPrint(
        'GR8_PROFILE frames=120 p50/p95/p99_us '
        'build=${stats((frame) => frame.buildDuration)} '
        'raster=${stats((frame) => frame.rasterDuration)} '
        'total=${stats((frame) => frame.totalSpan)}',
      );
      frames.clear();
    }
  });
  binding.waitUntilFirstFrameRasterized.then((_) {
    startup.stop();
    debugPrint('GR8_PROFILE first_raster_us=${startup.elapsedMicroseconds}');
  });
}
