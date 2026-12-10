import '../../library/domain/library.dart';
import 'playback.dart';

/// Application port. Only the canonical authenticated SDK adapter may supply
/// a live session. It must own the immutable resource and account binding.
abstract interface class MediaPlaybackAccess {
  Future<VideoPlaybackSession> authorize(LessonRef lesson);
}

/// Compatibility name for P05 adapters. Audio and video share one transport,
/// with a separately injected capability for each kind.
typedef VideoPlaybackAccess = MediaPlaybackAccess;

final class VideoPlaybackSession {
  const VideoPlaybackSession({required this.lesson, required this.source});

  final LessonRef lesson;
  final AuthorizedPlaybackSource source;
}

/// The invalidation stream is broadcast; close is idempotent and cancels all
/// outstanding requests. Renew is scoped to the original resource and device.
abstract interface class AuthorizedPlaybackSource implements PlaybackSource {
  String get watermark;
  Future<void> renew();
}

/// A separately authorized local session, never an online authorization
/// fallback. The adapter verifies its signed license before returning it.
abstract interface class OfflineAuthorizedPlaybackSource
    implements AuthorizedPlaybackSource {
  String get entryName;
  String get renditionManifest;
  Future<void> check();
}

abstract interface class OfflinePlaybackAccess {
  Future<OfflineVideoSession> authorizeOffline(LessonRef lesson);
}

final class OfflineVideoSession {
  const OfflineVideoSession({
    required this.lesson,
    required this.title,
    required this.source,
    this.resume,
  });
  final LessonRef lesson;
  final String title;
  final OfflineAuthorizedPlaybackSource source;
  final Duration? resume;
}

/// A manifest-advertised quality. IDs are local to the authorized relay.
final class PlaybackRendition {
  const PlaybackRendition({
    required this.id,
    required this.bitrate,
    this.height,
  });

  final int id;
  final int bitrate;
  final int? height;

  String get label => height == null
      ? '${(bitrate / 1000).round()} kbps'
      : '${height}p · ${(bitrate / 1000).round()} kbps';
}

final class PlaybackFrame {
  const PlaybackFrame({
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.buffer = Duration.zero,
    this.playing = false,
    this.buffering = false,
    this.completed = false,
    this.rate = 1,
    this.volume = 100,
    this.aspectRatio = 16 / 9,
  });

  final Duration position;
  final Duration duration;
  final Duration buffer;
  final bool playing;
  final bool buffering;
  final bool completed;
  final double rate;
  final double volume;
  final double aspectRatio;

  /// Native streams can report the same complete snapshot several times.
  bool sameValues(PlaybackFrame other) =>
      position == other.position &&
      duration == other.duration &&
      buffer == other.buffer &&
      playing == other.playing &&
      buffering == other.buffering &&
      completed == other.completed &&
      rate == other.rate &&
      volume == other.volume &&
      aspectRatio == other.aspectRatio;
}
