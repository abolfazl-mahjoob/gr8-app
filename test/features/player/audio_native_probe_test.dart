import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/player/data/hls_relay.dart';
import 'package:gr8_app/features/player/data/media_kit_engine.dart';
import 'package:gr8_app/features/player/domain/playback.dart';
import 'package:media_kit/media_kit.dart';

const enabled = bool.fromEnvironment('GR8_HLS_PROBE');

class _AudioFixture implements PlaybackSource {
  final requests = <(String, PlaybackObjectKind)>[];
  final events = StreamController<PlaybackProblem>.broadcast();
  @override
  final expiresAt = DateTime.now().add(const Duration(minutes: 5));
  @override
  Stream<PlaybackProblem> get invalidations => events.stream;
  @override
  Stream<List<int>> read(String object, PlaybackObjectKind kind) {
    requests.add((object, kind));
    return File('build/audio-probe/$object').openRead();
  }

  @override
  Future<void> close() => events.close();
}

void main() {
  test(
    'native audio-only AAC HLS plays and seeks through rotating keys',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      MediaKit.ensureInitialized();
      final source = _AudioFixture();
      final relay = await HlsRelay.start(source);
      addTearDown(relay.close);
      final player = Player(configuration: gr8PlayerConfiguration);
      addTearDown(player.dispose);
      final native = player.platform as NativePlayer;
      await native.setProperty('vid', 'no');
      await native.setProperty('ao', 'null');
      final errors = <String>[];
      final sub = player.stream.error.listen(errors.add);
      addTearDown(sub.cancel);
      await relay.prepare();
      expect(relay.renditions.length, 1);
      await player.open(Media(relay.renditionEntry(0).toString()));
      Future<void> until(Duration target) async {
        final deadline = DateTime.now().add(const Duration(seconds: 25));
        while (player.state.position < target) {
          if (DateTime.now().isAfter(deadline)) {
            throw StateError('Audio probe did not advance');
          }
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      }

      await until(const Duration(seconds: 2));
      expect(player.state.duration.inSeconds, greaterThanOrEqualTo(11));
      await player.setRate(1.5);
      await player.seek(const Duration(seconds: 8));
      await until(const Duration(seconds: 9));
      expect(
        source.requests
            .where((entry) => entry.$2 == PlaybackObjectKind.key)
            .map((entry) => entry.$1)
            .toSet()
            .length,
        greaterThanOrEqualTo(2),
      );
      expect(errors, isEmpty);
      await player.pause();
      expect(player.state.playing, isFalse);
    },
    skip: !enabled,
    timeout: const Timeout(Duration(seconds: 100)),
  );
}
