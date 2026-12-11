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
  Stream<List<int>> Function()? segmentStream;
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
    if (kind == PlaybackObjectKind.segment && segmentStream != null) {
      yield* segmentStream!();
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
  test('segment slabs preserve bytes from a reused upstream buffer', () async {
    final source = _Source();
    final reused = Uint8List(40000);
    source.segmentStream = () async* {
      reused.fillRange(0, reused.length, 17);
      yield reused;
      reused.fillRange(0, reused.length, 29);
      yield reused;
      reused.fillRange(0, reused.length, 0);
    };
    final relay = await HlsRelay.start(source);
    final client = HttpClient();
    addTearDown(relay.close);
    addTearDown(() => client.close(force: true));
    await relay.prepare();
    final variant = await (await client.getUrl(
      relay.renditionEntry(0),
    )).close();
    await variant.drain<void>();
    final response = await (await client.getUrl(
      relay.entry.resolve('low/part.ts'),
    )).close();
    expect(response.statusCode, 200);
    expect(response.contentLength, 80000);
    final body = await response.fold<BytesBuilder>(
      BytesBuilder(),
      (builder, chunk) => builder..add(chunk),
    );
    final bytes = body.takeBytes();
    expect(bytes.length, 80000);
    expect(bytes.take(40000).every((byte) => byte == 17), isTrue);
    expect(bytes.skip(40000).every((byte) => byte == 29), isTrue);
  });

  test('unaligned multi-slab segment never sends partial media', () async {
    final source = _Source();
    source.segmentStream = () async* {
      yield Uint8List(65536);
      yield Uint8List(1);
    };
    final relay = await HlsRelay.start(source);
    final client = HttpClient();
    addTearDown(relay.close);
    addTearDown(() => client.close(force: true));
    await relay.prepare();
    final variant = await (await client.getUrl(
      relay.renditionEntry(0),
    )).close();
    await variant.drain<void>();
    final failure = relay.failures.first;
    final response = await (await client.getUrl(
      relay.entry.resolve('low/part.ts'),
    )).close();
    expect(response.statusCode, 503);
    expect(await response.fold<int>(0, (n, chunk) => n + chunk.length), 0);
    expect(await failure, PlaybackProblem.invalidMedia);
  });

  test('concurrent preparation shares one master read', () async {
    final source = _Source();
    final relay = await HlsRelay.start(source);
    addTearDown(relay.close);
    await Future.wait([relay.prepare(), relay.prepare(), relay.prepare()]);
    expect(source.requests, [('master.m3u8', PlaybackObjectKind.manifest)]);
    expect(relay.renditions.length, 1);
  });

  for (final invalid in ['NaN', '0', '-1', '12.1', 'Infinity', '6,external']) {
    test('rejects invalid VOD duration $invalid before any key read', () async {
      final source = _Source();
      final original = utf8.decode(source.objects['low/index.m3u8']!);
      source.objects['low/index.m3u8'] = Uint8List.fromList(
        utf8.encode(original.replaceFirst('6.0', invalid)),
      );
      final relay = await HlsRelay.start(source);
      final client = HttpClient();
      addTearDown(relay.close);
      addTearDown(() => client.close(force: true));
      await relay.prepare();
      final failed = relay.failures.first;
      final response = await (await client.getUrl(
        relay.renditionEntry(0),
      )).close();
      expect(response.statusCode, 503);
      await response.drain<void>();
      expect(await failed, PlaybackProblem.invalidMedia);
      expect(
        source.requests.any((item) => item.$2 == PlaybackObjectKind.key),
        isFalse,
      );
    });
  }

  test(
    'no-store does not bypass key authority or count replayed segments',
    () async {
      final source = _Source();
      final relay = await HlsRelay.start(source);
      final client = HttpClient();
      addTearDown(relay.close);
      addTearDown(() => client.close(force: true));
      await relay.prepare();
      Future<void> get(Uri uri) async {
        final response = await (await client.getUrl(uri)).close();
        expect(response.statusCode, 200);
        expect(
          response.headers.value(HttpHeaders.cacheControlHeader),
          'no-store',
        );
        await response.drain<void>();
      }

      await get(relay.renditionEntry(0));
      await get(relay.entry.resolve('keys/first'));
      await get(relay.entry.resolve('keys/first'));
      expect(
        source.requests
            .where((item) => item.$2 == PlaybackObjectKind.key)
            .length,
        2,
      );
      await get(relay.entry.resolve('low/part.ts'));
      await get(relay.entry.resolve('low/part.ts'));
      expect(relay.bandwidthSamples, 1);
      relay.resetBandwidthEstimate();
      expect(relay.estimatedBitsPerSecond, isNull);
      await get(relay.entry.resolve('low/part.ts'));
      expect(relay.bandwidthSamples, 0);
    },
  );

  test('in-flight old-epoch segment cannot seed fresh bandwidth', () async {
    final source = _Source();
    final started = Completer<void>();
    final release = Completer<void>();
    source.segmentStream = () async* {
      if (!started.isCompleted) started.complete();
      await release.future;
      yield Uint8List(16);
    };
    final relay = await HlsRelay.start(source);
    final client = HttpClient();
    addTearDown(relay.close);
    addTearDown(() => client.close(force: true));
    await relay.prepare();
    final variant = await (await client.getUrl(
      relay.renditionEntry(0),
    )).close();
    await variant.drain<void>();

    final request = () async {
      final response = await (await client.getUrl(
        relay.entry.resolve('low/part.ts'),
      )).close();
      expect(response.statusCode, 200);
      await response.drain<void>();
    }();
    await started.future.timeout(const Duration(seconds: 5));
    relay.resetBandwidthEstimate();
    release.complete();
    await request.timeout(const Duration(seconds: 5));
    expect(relay.bandwidthSamples, 0);
    expect(relay.estimatedBitsPerSecond, isNull);

    // Replaying the same object is still not independent evidence.
    final replay = await (await client.getUrl(
      relay.entry.resolve('low/part.ts'),
    )).close();
    expect(replay.statusCode, 200);
    await replay.drain<void>();
    expect(relay.bandwidthSamples, 0);
  });

  test(
    'revocation cancels a partial segment before releasing any bytes',
    () async {
      final source = _Source();
      final started = Completer<void>();
      final cancelled = Completer<void>();
      final chunks = StreamController<List<int>>(
        onListen: () => started.complete(),
        onCancel: () => cancelled.complete(),
      );
      source.segmentStream = () => chunks.stream;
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
      var received = 0;
      final request = () async {
        try {
          final response = await (await client.getUrl(
            relay.entry.resolve('low/part.ts'),
          )).close();
          await for (final chunk in response) {
            received += chunk.length;
          }
        } catch (_) {
          // Revocation closes the local socket.
        }
      }();
      await started.future;
      chunks.add(Uint8List(16));
      source.events.add(PlaybackProblem.denied);
      expect(await failed, PlaybackProblem.denied);
      await cancelled.future.timeout(const Duration(seconds: 5));
      await request.timeout(const Duration(seconds: 5));
      expect(received, 0);
      expect(relay.isOpen, isFalse);
    },
  );
  test(
    'aggregate payload budget rejects concurrent oversized workload',
    () async {
      final source = _Source();
      final ready = Completer<void>();
      final controllers = <StreamController<List<int>>>[];
      source.segmentStream = () {
        final stream = StreamController<List<int>>();
        controllers.add(stream);
        if (controllers.length == 3) ready.complete();
        return stream.stream;
      };
      final relay = await HlsRelay.start(source);
      final client = HttpClient();
      addTearDown(relay.close);
      addTearDown(() => client.close(force: true));
      await relay.prepare();
      final variant = await (await client.getUrl(
        relay.renditionEntry(0),
      )).close();
      await variant.drain<void>();
      final failed = relay.failures.first;
      var received = 0;
      final requests = List.generate(3, (_) async {
        try {
          final response = await (await client.getUrl(
            relay.entry.resolve('low/part.ts'),
          )).close();
          await for (final chunk in response) {
            received += chunk.length;
          }
        } catch (_) {
          // Closing the relay may terminate the native HTTP connection.
        }
      });
      try {
        await ready.future.timeout(const Duration(seconds: 5));
        final chunk = Uint8List(1024 * 1024);
        // Each request is below 32 MiB; together they exceed the 64 MiB cap.
        for (var index = 0; index < 23; index++) {
          for (final controller in controllers) {
            controller.add(chunk);
          }
        }
        expect(
          await failed.timeout(const Duration(seconds: 10)),
          PlaybackProblem.unavailable,
        );
        await Future.wait(requests).timeout(const Duration(seconds: 5));
        expect(received, 0);
        expect(relay.isOpen, isFalse);
      } finally {
        await relay.close();
        for (final controller in controllers) {
          await controller.close();
        }
      }
    },
  );
}
