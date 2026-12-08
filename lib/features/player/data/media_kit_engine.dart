import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../domain/video_playback.dart';
import 'hls_relay.dart';
import 'playback_driver.dart';

const gr8PlayerConfiguration = PlayerConfiguration(
  title: 'GR8',
  osc: false,
  protocolWhitelist: ['http', 'tcp', 'crypto'],
  bufferSize: 16 * 1024 * 1024,
);

/// Native decoding/rendering only; all transport is scoped by HlsRelay.
final class MediaKitEngine implements PlaybackDriver {
  MediaKitEngine._(this._player, this._controller) {
    final stream = _player.stream;
    _subscriptions.addAll([
      stream.position.listen((_) => _emit()),
      stream.duration.listen((_) => _emit()),
      stream.buffer.listen((_) => _emit()),
      stream.playing.listen((_) => _emit()),
      stream.buffering.listen((_) => _emit()),
      stream.completed.listen((_) => _emit()),
      stream.rate.listen((_) => _emit()),
      stream.volume.listen((_) => _emit()),
      stream.videoParams.listen((_) => _emit()),
      stream.error.listen((_) {
        if (!_disposed) _failures.add(null);
      }),
    ]);
  }

  factory MediaKitEngine.create() {
    MediaKit.ensureInitialized();
    final player = Player(configuration: gr8PlayerConfiguration);
    return MediaKitEngine._(player, VideoController(player));
  }

  final Player _player;
  final VideoController _controller;
  final _frames = StreamController<PlaybackFrame>.broadcast();
  final _failures = StreamController<void>.broadcast();
  final _subscriptions = <StreamSubscription<Object?>>[];
  bool _disposed = false;

  @override
  PlaybackFrame get frame => PlaybackFrame(
    position: _player.state.position,
    duration: _player.state.duration,
    buffer: _player.state.buffer,
    playing: _player.state.playing,
    buffering: _player.state.buffering,
    completed: _player.state.completed,
    rate: _player.state.rate,
    volume: _player.state.volume,
    aspectRatio: _player.state.videoParams.aspect ?? 16 / 9,
  );

  void _emit() {
    if (!_disposed) _frames.add(frame);
  }

  @override
  Stream<PlaybackFrame> get frames => _frames.stream;

  @override
  Stream<void> get failures => _failures.stream;

  @override
  Future<void> open(HlsRelay relay) async {
    if (!relay.isOpen) throw StateError('Playback unavailable');
    await _player.open(Media(relay.entry.toString()), play: false);
    _emit();
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setRate(double rate) => _player.setRate(rate);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Widget surface() => Video(controller: _controller, controls: null);

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _player.dispose();
    await _frames.close();
    await _failures.close();
  }
}
