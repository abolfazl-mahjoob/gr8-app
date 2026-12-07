import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'hls_relay.dart';

/// Native decoding/rendering only; all transport is scoped by HlsRelay.
/// Construct only after a real authorized source is provided.
final class MediaKitEngine {
  MediaKitEngine._(this.player, this.controller);

  factory MediaKitEngine.create() {
    MediaKit.ensureInitialized();
    final player = Player(
      configuration: const PlayerConfiguration(
        title: 'GR8',
        osc: false,
        protocolWhitelist: ['http', 'tcp', 'crypto'],
        bufferSize: 16 * 1024 * 1024,
      ),
    );
    return MediaKitEngine._(player, VideoController(player));
  }

  final Player player;
  final VideoController controller;

  Future<void> open(HlsRelay relay) async {
    if (!relay.isOpen) throw StateError('Playback unavailable');
    await player.open(Media(relay.entry.toString()), play: false);
  }

  Widget surface() => Video(
    controller: controller,
    controls: NoVideoControls,
  );

  Future<void> dispose() => player.dispose();
}
