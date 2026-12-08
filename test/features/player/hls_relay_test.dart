import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/player/data/hls_relay.dart';
import 'package:gr8_app/features/player/domain/playback.dart';

class _Source implements PlaybackSource {
  final events = StreamController<PlaybackProblem>.broadcast();
  final requests = <(String, PlaybackObjectKind)>[];
  Stream<List<int>> Function()? keyStream;
  @override
  DateTime expiresAt = DateTime.now().add(const Duration(minutes: 5));
  @override
  Stream<PlaybackProblem> get invalidations => events.stream;
  final objects = <String, Uint8List>{
    'master.m3u8': Uint8List.fromList(
      utf8.encode(
        '#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=800000\nlow/index.m3u8\n',
      ),
    ),
    'low/index.m3u8': Uint8List.fromList(
      utf8.encode(
        '#EXTM3U\n#EXT-X-KEY:METHOD=AES-128,URI="../keys/first",IV=0x00000000000000000000000000000001\n'
        '#EXTINF:6.0,\npart.ts\n#EXT-X-ENDLIST\n',
      ),
    ),
    'keys/first': Uint8List(16),
    'low/part.ts': Uint8List(16),
  };
  @override
  Stream<List<int>> read(String object, PlaybackObjectKind kind) async* {
    requests.add((object, kind));
    if (kind == PlaybackObjectKind.key && keyStream != null) {
      yield* keyStream!();
      return;
    }
    yield objects[object] ??
        (throw const PlaybackFailure(PlaybackProblem.denied));
  }

  @override
  Future<void> close() => events.close();
}

void main() {
  test('relay admits only manifest-scoped typed requests', () async {
    final source = _Source();
    final relay = await HlsRelay.start(source);
    final client = HttpClient();
    addTearDown(relay.close);
    addTearDown(() => client.close(force: true));
    Future<int> get(Uri uri) async {
      final response = await (await client.getUrl(uri)).close();
      await response.drain<void>();
      return response.statusCode;
    }

    expect(await get(relay.entry.resolve('keys/first')), 404);
    expect(await get(relay.entry), 200);
    expect(relay.renditions.single.bitrate, 800000);
    expect(relay.renditionEntry(0), relay.entry.resolve('low/index.m3u8'));
    expect(() => relay.renditionEntry(1), throwsA(isA<PlaybackFailure>()));
    expect(await get(relay.entry.resolve('low/index.m3u8')), 200);
    expect(await get(relay.entry.resolve('keys/first')), 200);
    expect(await get(relay.entry.resolve('low/part.ts')), 200);
    expect(await get(relay.entry.resolve('other.ts')), 404);
    expect(await get(relay.entry.replace(path: '/invalid/master.m3u8')), 403);
    expect(source.requests, [
      ('master.m3u8', PlaybackObjectKind.manifest),
      ('low/index.m3u8', PlaybackObjectKind.manifest),
      ('keys/first', PlaybackObjectKind.key),
      ('low/part.ts', PlaybackObjectKind.segment),
    ]);
    source.expiresAt = DateTime.now().subtract(const Duration(seconds: 1));
    expect(await get(relay.entry), 403);
  });

  test('relay refuses manifests that point outside the local scope', () async {
    final source = _Source();
    source.objects['master.m3u8'] = Uint8List.fromList(
      utf8.encode(
        '#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=800000\nhttps://example.invalid/a.m3u8\n',
      ),
    );
    final relay = await HlsRelay.start(source);
    final client = HttpClient();
    addTearDown(relay.close);
    addTearDown(() => client.close(force: true));
    final failed = relay.failures.first;
    final response = await (await client.getUrl(relay.entry)).close();
    expect(response.statusCode, 503);
    await response.drain<void>();
    expect(source.requests.length, 1);
    expect(await failed, PlaybackProblem.invalidMedia);
    expect(relay.isOpen, isFalse);
  });
  test('duplicate segment IV is rejected before admitting media', () async {
    final source = _Source();
    source.objects['low/index.m3u8'] = Uint8List.fromList(
      utf8.encode(
        '#EXTM3U\n'
        '#EXT-X-KEY:METHOD=AES-128,URI="../keys/first",IV=0x00000000000000000000000000000001\n'
        '#EXTINF:6.0,\npart.ts\n'
        '#EXT-X-KEY:METHOD=AES-128,URI="../keys/first",IV=0x00000000000000000000000000000001\n'
        '#EXTINF:6.0,\nother.ts\n#EXT-X-ENDLIST\n',
      ),
    );
    final relay = await HlsRelay.start(source);
    final client = HttpClient();
    addTearDown(relay.close);
    addTearDown(() => client.close(force: true));
    final master = await (await client.getUrl(relay.entry)).close();
    await master.drain<void>();
    final failed = relay.failures.first;
    final response = await (await client.getUrl(
      relay.entry.resolve('low/index.m3u8'),
    )).close();
    await response.drain<void>();
    expect(response.statusCode, 503);
    expect(await failed, PlaybackProblem.invalidMedia);
    expect(relay.isOpen, isFalse);
  });
  test('oversized streamed key cancels upstream and fails closed', () async {
    final source = _Source();
    var cancelled = false;
    final chunks = StreamController<List<int>>(
      onCancel: () {
        cancelled = true;
      },
    );
    source.keyStream = () => chunks.stream;
    final relay = await HlsRelay.start(source);
    final client = HttpClient();
    addTearDown(relay.close);
    addTearDown(() => client.close(force: true));
    addTearDown(chunks.close);
    await relay.prepare();
    final variant = await (await client.getUrl(
      relay.renditionEntry(0),
    )).close();
    await variant.drain<void>();
    final failed = relay.failures.first;
    chunks.add(Uint8List(16));
    chunks.add(Uint8List(1));
    final response = await (await client.getUrl(
      relay.entry.resolve('keys/first'),
    )).close();
    await response.drain<void>();
    expect(response.statusCode, 503);
    expect(await failed, PlaybackProblem.invalidMedia);
    expect(cancelled, isTrue);
    expect(relay.isOpen, isFalse);
  });
}
