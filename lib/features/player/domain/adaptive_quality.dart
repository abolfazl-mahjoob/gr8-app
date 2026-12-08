import 'video_playback.dart';

/// Conservative, reopen-based adaptation. This is not seamless segment ABR.
final class AdaptiveQualityPolicy {
  const AdaptiveQualityPolicy();

  int? choose({
    required List<PlaybackRendition> renditions,
    required int current,
    required PlaybackFrame frame,
    required double? bitsPerSecond,
    required int samples,
    required Duration sinceSwitch,
  }) {
    if (!frame.playing ||
        frame.completed ||
        frame.position < Duration.zero ||
        frame.duration <= Duration.zero ||
        frame.position > frame.duration ||
        !frame.rate.isFinite ||
        frame.rate < 0.5 ||
        frame.rate > 2 ||
        renditions.any((value) => value.bitrate <= 0) ||
        renditions.map((value) => value.id).toSet().length !=
            renditions.length ||
        frame.duration - frame.position < const Duration(seconds: 12) ||
        bitsPerSecond == null ||
        !bitsPerSecond.isFinite ||
        bitsPerSecond <= 0 ||
        samples < 3) {
      return null;
    }
    final sorted = [...renditions]
      ..sort((a, b) => a.bitrate.compareTo(b.bitrate));
    final index = sorted.indexWhere((value) => value.id == current);
    if (index < 0) return null;
    final speed = frame.rate < 1 ? 1.0 : frame.rate;
    final budget = bitsPerSecond / speed;
    final buffer = frame.buffer - frame.position;
    if (index > 0 &&
        sinceSwitch >= const Duration(seconds: 8) &&
        (frame.buffering || buffer < const Duration(seconds: 8)) &&
        budget < sorted[index].bitrate * 1.3) {
      final lower = sorted
          .take(index)
          .where((value) => value.bitrate * 1.3 <= budget);
      return lower.isEmpty ? sorted.first.id : lower.last.id;
    }
    if (index + 1 < sorted.length &&
        sinceSwitch >= const Duration(seconds: 20) &&
        !frame.buffering &&
        buffer >= const Duration(seconds: 12) &&
        budget >= sorted[index + 1].bitrate * 1.7) {
      return sorted[index + 1].id;
    }
    return null;
  }
}
