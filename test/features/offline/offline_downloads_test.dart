import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/offline/data/offline_downloads.dart';
import 'package:gr8_app/features/offline/data/offline_playback.dart';
import 'package:gr8_app/features/offline/data/offline_store.dart';
import 'package:gr8_app/features/offline/domain/offline.dart';
import 'package:gr8_app/features/offline/presentation/offline_bloc.dart';
import 'package:gr8_app/features/player/data/hls_relay.dart';
import 'package:gr8_app/features/player/domain/playback.dart';

import 'offline_fixture.dart';

void main() {
  late Directory root;
  late FixtureAuthority authority;
  late OfflineStore store;
  late OfflineDownloads downloads;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('gr8-offline-test-');
    authority = FixtureAuthority();
    store = OfflineStore(root, quotaBytes: 1024 * 1024);
    downloads = OfflineDownloads(authority, store);
  });

  tearDown(() async {
    await downloads.close();
    await authority.close();
    await root.delete(recursive: true);
  });

  Future<void> download() async {
    await downloads.enqueue(offlineLesson, offlineBinding.rendition);
    await downloads.waitForIdle();
    expect(downloads.states.single.stage, DownloadStage.complete);
  }

  test(
    'complete download is reverified on restart without storing keys',
    () async {
      await download();
      expect(await store.usage(), authority.package.totalBytes);
      expect(authority.fetched, authority.media.keys);
      expect(authority.keys, isEmpty);
      await downloads.close();
      final restart = OfflineStore(root, quotaBytes: 1024 * 1024);
      downloads = OfflineDownloads(authority, restart);
      await downloads.restore();
      expect(downloads.states.single.stage, DownloadStage.complete);
      expect(downloads.states.single.received, authority.package.totalBytes);
      expect(authority.fetched.length, authority.media.length);
    },
  );

  test('interrupted download resumes only missing verified objects', () async {
    final started = Completer<void>();
    final cancelled = Completer<void>();
    final blocked = StreamController<List<int>>(
      onCancel: () {
        if (!cancelled.isCompleted) cancelled.complete();
      },
    );
    addTearDown(blocked.close);
    authority.overrideFetch = (object) {
      if (object.name.endsWith('.ts')) {
        started.complete();
        return blocked.stream;
      }
      return Stream.value(authority.media[object.name]!);
    };
    await downloads.enqueue(offlineLesson, offlineBinding.rendition);
    await started.future.timeout(const Duration(seconds: 5));
    downloads.pause(offlineBinding);
    await cancelled.future.timeout(const Duration(seconds: 5));
    await downloads.waitForIdle();
    expect(downloads.states.single.stage, DownloadStage.paused);
    final verified = await store.verifiedBytes(authority.package);
    expect(verified, authority.package.totalBytes - 16);
    authority.overrideFetch = null;
    await downloads.resume(offlineBinding);
    await downloads.waitForIdle();
    expect(downloads.states.single.stage, DownloadStage.complete);
    expect(authority.fetched.where((name) => name == 'master.m3u8').length, 1);
    expect(authority.fetched.where((name) => name.endsWith('.ts')).length, 2);
    expect(await store.usage(), authority.package.totalBytes);
  });

  test('quota refuses package before downloading objects', () async {
    await downloads.close();
    store = OfflineStore(root, quotaBytes: authority.package.totalBytes - 1);
    downloads = OfflineDownloads(authority, store);
    await downloads.enqueue(offlineLesson, offlineBinding.rendition);
    await downloads.waitForIdle();
    expect(downloads.states.single.problem, OfflineProblem.quota);
    expect(authority.fetched, isEmpty);
  });

  test('tampered object is blocked and explicit resume repairs it', () async {
    await download();
    final files = await root
        .list(recursive: true)
        .where((entity) => entity is File)
        .cast<File>()
        .toList();
    final segment = files.singleWhere((file) => file.lengthSync() == 16);
    await segment.writeAsBytes(Uint8List(16)..[0] = 9);
    final playback = StoredPlaybackAccess(authority, store, offlineBinding);
    await expectLater(
      playback.authorizeOffline(offlineLesson),
      throwsA(
        isA<PlaybackFailure>().having(
          (error) => error.problem,
          'problem',
          PlaybackProblem.invalidMedia,
        ),
      ),
    );
    await downloads.close();
    downloads = OfflineDownloads(authority, store);
    await downloads.restore();
    expect(downloads.states.single.problem, OfflineProblem.corrupt);
    await downloads.resume(offlineBinding);
    await downloads.waitForIdle();
    expect(downloads.states.single.stage, DownloadStage.complete);
    expect(authority.fetched.where((name) => name.endsWith('.ts')).length, 2);
  });

  test('oversized response is rejected and leaves no partial file', () async {
    authority.overrideFetch = (object) =>
        Stream.value([...authority.media[object.name]!, 1]);
    await downloads.enqueue(offlineLesson, offlineBinding.rendition);
    await downloads.waitForIdle();
    expect(downloads.states.single.problem, OfflineProblem.corrupt);
    expect(await store.usage(refresh: true), 0);
    expect(
      await root
          .list(recursive: true)
          .where((entity) => entity is File)
          .isEmpty,
      isTrue,
    );
  });

  test(
    'offline playback uses one admitted rendition and no stored raw keys',
    () async {
      await download();
      final access = StoredPlaybackAccess(authority, store, offlineBinding);
      final session = await access.authorizeOffline(offlineLesson);
      final relay = await HlsRelay.start(session.source);
      addTearDown(relay.close);
      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      Future<int> get(Uri uri) async {
        final response = await (await client.getUrl(uri)).close();
        await response.drain<void>();
        return response.statusCode;
      }

      await relay.prepare();
      expect(relay.renditions.length, 1);
      expect(relay.renditions.single.bitrate, 400000);
      expect(await get(relay.entry.resolve('high/index.m3u8')), 404);
      expect(await get(relay.renditionEntry(0)), 200);
      expect(await get(relay.entry.resolve('keys/first')), 200);
      expect(await get(relay.entry.resolve('low/part.ts')), 200);
      expect(authority.keys, ['keys/first']);
      expect(await store.usage(), authority.package.totalBytes);
      final invalid = session.source.invalidations.first;
      await authority.revoke(offlineBinding);
      expect(await invalid, PlaybackProblem.denied);
      await expectLater(
        session.source.check(),
        throwsA(isA<PlaybackFailure>()),
      );
    },
  );

  test('expired and cross-device packages cannot authorize playback', () async {
    await download();
    final other = (
      account: offlineBinding.account,
      device: 'different-device',
      lesson: offlineLesson,
      asset: offlineBinding.asset,
      generation: offlineBinding.generation,
      rendition: offlineBinding.rendition,
    );
    await expectLater(
      StoredPlaybackAccess(
        authority,
        store,
        other,
      ).authorizeOffline(offlineLesson),
      throwsA(
        isA<PlaybackFailure>().having(
          (error) => error.problem,
          'problem',
          PlaybackProblem.denied,
        ),
      ),
    );
    authority.now = authority.expires;
    await expectLater(
      StoredPlaybackAccess(
        authority,
        store,
        offlineBinding,
      ).authorizeOffline(offlineLesson),
      throwsA(
        isA<PlaybackFailure>().having(
          (error) => error.problem,
          'problem',
          PlaybackProblem.expired,
        ),
      ),
    );
  });

  test('deleting download revokes the grant and removes ciphertext', () async {
    await download();
    await downloads.remove(offlineBinding);
    expect(authority.revoked, isTrue);
    expect(downloads.states, isEmpty);
    expect(await store.usage(refresh: true), 0);
  });
  test(
    'explicit logout locks the authority and removes local ciphertext',
    () async {
      await download();
      await downloads.lockSession();
      expect(downloads.available, isFalse);
      expect(downloads.states, isEmpty);
      expect(await store.usage(refresh: true), 0);
      await expectLater(
        StoredPlaybackAccess(
          authority,
          store,
          offlineBinding,
        ).authorizeOffline(offlineLesson),
        throwsA(isA<PlaybackFailure>()),
      );
    },
  );
  test('logout serializes cleanup with an already admitted removal', () async {
    await download();
    final removing = downloads.remove(offlineBinding);
    await downloads.lockSession();
    await removing;
    expect(downloads.available, isFalse);
    expect(downloads.states, isEmpty);
    expect(await store.usage(refresh: true), 0);
  });
  test(
    'asset binding isolates equal generations of different assets',
    () async {
      final differentAsset = (
        account: offlineBinding.account,
        device: offlineBinding.device,
        lesson: offlineLesson,
        asset: 'different-asset',
        generation: offlineBinding.generation,
        rendition: offlineBinding.rendition,
      );
      expect(store.slot(differentAsset), isNot(store.slot(offlineBinding)));
      await download();
      await expectLater(
        StoredPlaybackAccess(
          authority,
          store,
          differentAsset,
        ).authorizeOffline(offlineLesson),
        throwsA(isA<PlaybackFailure>()),
      );
    },
  );

  test('read after deletion cannot recreate a package directory', () async {
    await download();
    await downloads.remove(offlineBinding);
    expect(await store.verifiedBytes(authority.package), 0);
    expect(await root.list().isEmpty, isTrue);
  });

  test('revocation fences a delayed download authorization', () async {
    await downloads.restore();
    final started = Completer<void>();
    final response = Completer<OfflinePackage>();
    final oldGrant = authority.package;
    authority.overrideAuthorize = () {
      started.complete();
      return response.future;
    };
    final pending = downloads.enqueue(offlineLesson, offlineBinding.rendition);
    final denied = expectLater(pending, throwsA(isA<OfflineFailure>()));
    await started.future;
    final hidden = downloads.changes.firstWhere((entries) => entries.isEmpty);
    await authority.revoke(offlineBinding);
    await hidden;
    response.complete(oldGrant);
    await denied;
    await downloads.waitForIdle();
    expect(downloads.states, isEmpty);
    expect(authority.fetched, isEmpty);
  });

  test(
    'authority stream failure locks the queue and purges the root',
    () async {
      await download();
      final hidden = downloads.changes.firstWhere((entries) => entries.isEmpty);
      authority.changes.addError(StateError('private authority error'));
      await hidden;
      await downloads.lockSession();
      expect(downloads.available, isFalse);
      expect(authority.authorized, isFalse);
      expect(await store.usage(refresh: true), 0);
    },
  );

  test(
    'view uses trusted time and clears options after identity loss',
    () async {
      await download();
      final bloc = OfflineBloc(downloads, offlineLesson);
      addTearDown(bloc.close);
      await bloc.load();
      expect(bloc.state.ready(bloc.state.downloads.single), isTrue);
      expect(bloc.state.used, authority.package.totalBytes);
      expect(bloc.state.options, isNotEmpty);
      bloc.selectFilter(DownloadFilter.ready);
      expect(bloc.state.matches(bloc.state.downloads.single), isTrue);
      authority.now = authority.expires;
      await bloc.refreshTrustedTime();
      expect(bloc.state.ready(bloc.state.downloads.single), isFalse);
      expect(bloc.state.matches(bloc.state.downloads.single), isFalse);
      authority.overrideClock = () async =>
          throw const OfflineFailure(OfflineProblem.unavailable);
      await bloc.refreshTrustedTime();
      expect(bloc.state.trustedTime, isNull);
      await downloads.lockSession();
      await bloc.refreshTrustedTime();
      expect(bloc.state.available, isFalse);
      expect(bloc.state.options, isEmpty);
      expect(bloc.state.downloads, isEmpty);
    },
  );
}
