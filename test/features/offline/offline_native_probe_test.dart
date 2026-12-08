import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/offline/data/offline_downloads.dart';
import 'package:gr8_app/features/offline/data/offline_playback.dart';
import 'package:gr8_app/features/offline/data/offline_store.dart';
import 'package:gr8_app/features/offline/domain/offline.dart';
import 'package:gr8_app/features/player/data/hls_relay.dart';
import 'package:gr8_app/features/player/data/media_kit_engine.dart';
import 'package:media_kit/media_kit.dart';

import 'offline_fixture.dart';

const enabled = bool.fromEnvironment('GR8_HLS_PROBE');

void main() {
  test(
    'native player decodes stored encrypted selected rendition',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      MediaKit.ensureInitialized();
      final media = <String, List<int>>{};
      final fixture = Directory('build/player-probe');
      for (final file
          in await fixture
              .list(recursive: true)
              .where((entity) => entity is File)
              .cast<File>()
              .toList()) {
        final name = file.path.substring(fixture.path.length + 1);
        if (name == 'master.m3u8' || name.startsWith('v0/')) {
          media[name] = await file.readAsBytes();
        }
      }
      final authority = FixtureAuthority(media: media);
      authority.overrideKey = (name) async {
        if (!RegExp(r'^keys/key-[0-9]{6}$').hasMatch(name)) {
          throw const OfflineFailure(OfflineProblem.denied);
        }
        return File('${fixture.path}/$name').readAsBytes();
      };
      final root = await Directory.systemTemp.createTemp('gr8-offline-probe-');
      final store = OfflineStore(root, quotaBytes: 32 * 1024 * 1024);
      final downloads = OfflineDownloads(authority, store);
      addTearDown(() async {
        await downloads.close();
        await authority.close();
        await root.delete(recursive: true);
      });
      await downloads.enqueue(offlineLesson, offlineBinding.rendition);
      await downloads.waitForIdle();
      expect(downloads.states.single.stage, DownloadStage.complete);
      final fetched = authority.fetched.length;
      expect(authority.keys, isEmpty);
      final session = await StoredPlaybackAccess(
        authority,
        store,
        offlineBinding,
      ).authorizeOffline(offlineLesson);
      final relay = await HlsRelay.start(session.source);
      addTearDown(relay.close);
      await relay.prepare();
      expect(relay.renditions.length, 1);
      final player = Player(configuration: gr8PlayerConfiguration);
      addTearDown(player.dispose);
      final native = player.platform as NativePlayer;
      await native.setProperty('vo', 'null');
      await native.setProperty('ao', 'null');
      await native.setProperty('vid', 'auto');
      await player.open(Media(relay.renditionEntry(0).toString()));
      final deadline = DateTime.now().add(const Duration(seconds: 25));
      while (player.state.position < const Duration(seconds: 2)) {
        if (DateTime.now().isAfter(deadline)) {
          throw StateError('Offline native probe did not decode');
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(player.state.videoParams.h, 180);
      await player.seek(const Duration(seconds: 8));
      final seekDeadline = DateTime.now().add(const Duration(seconds: 20));
      while (player.state.position < const Duration(seconds: 9)) {
        if (DateTime.now().isAfter(seekDeadline)) {
          throw StateError('Offline native seek did not complete');
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(authority.keys.toSet().length, greaterThanOrEqualTo(2));
      expect(authority.fetched.length, fetched);
      expect(await store.usage(), authority.package.totalBytes);
      await player.pause();
    },
    skip: !enabled,
    timeout: const Timeout(Duration(seconds: 100)),
  );
}
