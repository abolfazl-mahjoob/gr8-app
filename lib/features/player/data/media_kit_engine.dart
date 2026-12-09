import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../domain/playback.dart';
import '../domain/video_playback.dart';
import 'hls_relay.dart';
import 'native_capture_guard.dart';
import 'playback_driver.dart';

const gr8PlayerConfiguration = PlayerConfiguration(
  title: 'GR8',
  osc: false,
  protocolWhitelist: ['http', 'tcp', 'crypto'],
  bufferSize: 16 * 1024 * 1024,
);

/// Native decoding/rendering only; all transport is scoped by HlsRelay.
final class MediaKitEngine implements PlaybackDriver, PlaybackQualityDriver {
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

  factory MediaKitEngine.createAudio() {
    MediaKit.ensureInitialized();
    final player = Player(configuration: gr8PlayerConfiguration);
    return MediaKitEngine._(player, null);
  }

  final Player _player;
  final VideoController? _controller;
  final _frames = StreamController<PlaybackFrame>.broadcast();
  final _failures = StreamController<void>.broadcast();
  final _subscriptions = <StreamSubscription<Object?>>[];
  bool _disposed = false;
  Future<CaptureLease>? _capture;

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
    if (!relay.isOpen || _disposed) {
      throw StateError('Playback unavailable');
    }
    if (_controller != null) {
      _capture ??= NativeCaptureGuard.shared.acquire(() {
        if (!_disposed) _failures.add(null);
      });
      await _capture;
      if (_disposed || !relay.isOpen) {
        throw StateError('Playback unavailable');
      }
    }
    if (_controller == null && _player.platform is NativePlayer) {
      await (_player.platform as NativePlayer).setProperty('vid', 'no');
    }
    await relay.prepare();
    if (_disposed || !relay.isOpen) {
      throw StateError('Playback unavailable');
    }
    final initial = relay.initialRendition;
    final uri = initial == null
        ? relay.entry
        : relay.renditionEntry(initial.id);
    await _player.open(Media(uri.toString()), play: false);
    _emit();
  }

  @override
  Future<void> selectRendition(HlsRelay relay, int id) =>
      switchProtectedRendition(_player, relay, id);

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
  Widget surface() {
    final controller = _controller;
    return controller == null
        ? const SizedBox.expand()
        : Video(controller: controller, controls: null);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    // Release only after the native player has disposed. An acquire still
    // in flight is drained here, not left to unlock a newer player.
    await _player.dispose();
    final pending = _capture;
    if (pending != null) {
      CaptureLease? lease;
      try {
        lease = await pending;
      } catch (_) {
        // Admission failed; the guard already attempted cleanup.
      }
      await lease?.close();
    }
    await _frames.close();
    await _failures.close();
  }
}

/// Reopen only an admitted rendition on the existing relay. Keep the grant,
/// playback position, rate and volume; fail closed if restoration fails.
/// Used by the same native capability probe as the production engine.
Future<void> switchProtectedRendition(
  Player player,
  HlsRelay relay,
  int id,
) async {
  final uri = relay.renditionEntry(id);
  final previous = player.state;
  await player.pause();
  await player.open(Media(uri.toString()), play: false);
  final clock = Stopwatch()..start();
  Future<void> waitFor(bool Function() predicate) async {
    while (!predicate()) {
      if (!relay.isOpen || clock.elapsed >= const Duration(seconds: 12)) {
        throw const PlaybackFailure(PlaybackProblem.unavailable);
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    if (!relay.isOpen) {
      throw const PlaybackFailure(PlaybackProblem.expired);
    }
  }

  await waitFor(() => player.state.duration > Duration.zero);
  final duration = player.state.duration.inMilliseconds;
  final target = Duration(
    milliseconds: previous.position.inMilliseconds.clamp(0, duration).toInt(),
  );
  if (target > Duration.zero) {
    await player.seek(target);
    await waitFor(
      () =>
          (player.state.position - target).abs() <=
          const Duration(milliseconds: 500),
    );
  }
  await player.setRate(previous.rate);
  await player.setVolume(previous.volume);
  if (!relay.isOpen) {
    throw const PlaybackFailure(PlaybackProblem.expired);
  }
  if (previous.playing && !previous.completed) await player.play();
}
