import 'package:flutter/widgets.dart';

import '../domain/video_playback.dart';
import 'hls_relay.dart';

abstract interface class PlaybackDriver {
  PlaybackFrame get frame;
  Stream<PlaybackFrame> get frames;
  Stream<void> get failures;
  Future<void> open(HlsRelay relay);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> setRate(double rate);
  Future<void> setVolume(double volume);
  Widget surface();
  Future<void> dispose();
}

/// Implemented only by engines that can reopen a validated rendition and
/// restore the previous playback position without changing authorization.
abstract interface class PlaybackQualityDriver {
  Future<void> selectRendition(HlsRelay relay, int id);
}
