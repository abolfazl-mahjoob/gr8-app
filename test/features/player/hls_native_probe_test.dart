import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/player/data/hls_relay.dart';
import 'package:gr8_app/features/player/data/media_kit_engine.dart';
import 'package:gr8_app/features/player/domain/playback.dart';
import 'package:media_kit/media_kit.dart';

const enabled = bool.fromEnvironment('GR8_HLS_PROBE');

class _Fixture implements PlaybackSource {
  final requests = <(String, PlaybackObjectKind)>[];
  final events = StreamController<PlaybackProblem>.broadcast();
  @override
  DateTime get expiresAt => _expiry;
  final _expiry = DateTime.now().add(const Duration(minutes: 5));
  @override
  Stream<PlaybackProblem> get invalidations => events.stream;
  @override
  Future<Uint8List> read(String object, PlaybackObjectKind kind) async {
    requests.add((object, kind));
    return File('build/player-probe/$object').readAsBytes();
  }

  @override
  Future<void> close() => events.close();
}

Future<void> _until(
  bool Function() condition,
  String Function() diagnostic,
) async {
  final deadline = DateTime.now().add(const Duration(seconds: 25));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      throw StateError('Native playback probe timed out: ${diagnostic()}');
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
}

void main() {
  test(
    'libmpv decodes encrypted VOD through scoped relay and seeks across keys',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      MediaKit.ensureInitialized();
      final source = _Fixture();
      final relay = await HlsRelay.start(source);
      addTearDown(relay.close);
      final player = Player(configuration: gr8PlayerConfiguration);
      addTearDown(player.dispose);
      // The fixture is video-only, and this test has no Flutter texture.
      // media_kit disables video until a VideoController is attached.
      // Enable headless decoding explicitly without changing app options.
      final native = player.platform as NativePlayer;
      await native.setProperty('vo', 'null');
      await native.setProperty('ao', 'null');
      await native.setProperty('vid', 'auto');
      final failures = <String>[];
      final errors = player.stream.error.listen((message) {
        failures.add(message.replaceAll(relay.entry.toString(), '[fixture]'));
      });
      addTearDown(errors.cancel);
      await relay.prepare();
      final initial = relay.initialRendition!;
      expect(initial.id, 0);
      await player
          .open(Media(relay.renditionEntry(initial.id).toString()), play: true)
          .timeout(const Duration(seconds: 25));
      await _until(
        () => player.state.position >= const Duration(seconds: 2),
        () =>
            'initial playback; position=${player.state.position}, '
            'duration=${player.state.duration}, '
            'playing=${player.state.playing}, '
            'requests=${source.requests}, errors=${failures.length}',
      );
      expect(player.state.duration.inSeconds, greaterThanOrEqualTo(11));
      await player.seek(const Duration(seconds: 8));
      await _until(
        () => player.state.position >= const Duration(seconds: 9),
        () =>
            'seek; position=${player.state.position}, '
            'requests=${source.requests}, errors=${failures.length}',
      );
      expect(
        source.requests
            .where((entry) => entry.$2 == PlaybackObjectKind.key)
            .map((entry) => entry.$1)
            .toSet()
            .length,
        greaterThanOrEqualTo(2),
      );
      expect(
        source.requests.any((entry) => entry.$2 == PlaybackObjectKind.segment),
        isTrue,
      );
      expect(failures.length, 0);
      await player.pause();
      expect(relay.renditions.length, 2);
      expect(relay.initialRendition?.id, 0);
      expect(relay.bandwidthSamples, greaterThanOrEqualTo(3));
      expect(relay.estimatedBitsPerSecond, greaterThan(0));
      await switchProtectedRendition(player, relay, 0);
      await _until(
        () => player.state.videoParams.h == 180,
        () => 'low rendition height=${player.state.videoParams.h}',
      );
      expect(player.state.playing, isFalse);
      final saved = player.state.position;
      await switchProtectedRendition(player, relay, 1);
      await _until(
        () => player.state.videoParams.h == 270,
        () => 'high rendition height=${player.state.videoParams.h}',
      );
      expect(
        (player.state.position - saved).abs(),
        lessThanOrEqualTo(const Duration(milliseconds: 500)),
      );
      expect(player.state.playing, isFalse);
      expect(failures, isEmpty);
    },
    skip: !enabled,
    timeout: const Timeout(Duration(seconds: 150)),
  );
}
