import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../domain/playback.dart';
import '../domain/video_playback.dart';

/// Candidate local transport. Not a public web server, cache or API proxy.
/// The native engine sees only relative, scoped HLS objects. No upstream
/// URLs, headers, cookies or credentials are passed to it.
final class HlsRelay {
  HlsRelay._(this._server, this._source, this._capability, this._entry) {
    _objects[_entry] = PlaybackObjectKind.manifest;
    _invalidations = _source.invalidations.listen(
      _fail,
      onError: (Object _) => _fail(PlaybackProblem.unavailable),
      onDone: () => _fail(PlaybackProblem.unavailable),
    );
    _requests = _server.listen(
      (request) => unawaited(_serve(request)),
      onError: (Object _) => _fail(PlaybackProblem.unavailable),
    );
  }

  static final _part = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_.-]{0,95}$');
  static const _maxBufferedBytes = 64 * 1024 * 1024;
  static const _limits = {
    PlaybackObjectKind.manifest: 2 * 1024 * 1024,
    PlaybackObjectKind.segment: 32 * 1024 * 1024,
    PlaybackObjectKind.key: 16,
  };

  final HttpServer _server;
  final PlaybackSource _source;
  final String _capability;
  final String _entry;
  final _objects = <String, PlaybackObjectKind>{};
  final _manifests = <String, Uint8List>{};
  final _ivs = <String, String>{};
  final _renditions = <(PlaybackRendition, String)>[];
  final _clock = Stopwatch()..start();
  final _samples = <(Duration, int, int)>[];
  final _sampledSegments = <String>{};
  int _bandwidthEpoch = 0;
  final _reads = <StreamIterator<List<int>>>{};
  int _bufferedBytes = 0;
  Future<void>? _preparing;

  List<(Duration, int, int)> get _recentSamples => _samples
      .where(
        (sample) => _clock.elapsed - sample.$1 < const Duration(seconds: 30),
      )
      .toList();

  int get bandwidthSamples => _recentSamples.length;

  double? get estimatedBitsPerSecond {
    final samples = _recentSamples;
    if (samples.isEmpty) return null;
    final bytes = samples.fold<int>(0, (sum, sample) => sum + sample.$2);
    final micros = samples.fold<int>(0, (sum, sample) => sum + sample.$3);
    return bytes * 8000000 / micros;
  }

  /// A new quality needs fresh transfer evidence; repeated objects still do
  /// not count as independent samples. No credentials enter telemetry.
  void resetBandwidthEstimate() {
    _bandwidthEpoch++;
    _samples.clear();
  }

  void _sample(String object, int bytes, Duration elapsed, int epoch) {
    // Repeated objects and reads started before a discontinuity cannot
    // become fresh bandwidth evidence for the new playback window.
    if (!_sampledSegments.add(object) || epoch != _bandwidthEpoch) return;
    _samples.add((_clock.elapsed, bytes, max(elapsed.inMicroseconds, 50000)));
    if (_samples.length > 6) _samples.removeAt(0);
  }

  final _failures = StreamController<PlaybackProblem>.broadcast();

  Stream<PlaybackProblem> get failures => _failures.stream;

  void _fail(PlaybackProblem problem) {
    if (_closed) return;
    _closed = true;
    _failures.add(problem);
    unawaited(close());
  }

  late final StreamSubscription<PlaybackProblem> _invalidations;
  late final StreamSubscription<HttpRequest> _requests;
  bool _closed = false;
  int _active = 0;
  Future<void>? _closing;

  Uri get entry => Uri(
    scheme: 'http',
    host: InternetAddress.loopbackIPv4.address,
    port: _server.port,
    path: '/$_capability/$_entry',
  );

  bool get isOpen => !_closed && DateTime.now().isBefore(_source.expiresAt);

  List<PlaybackRendition> get renditions =>
      List.unmodifiable(_renditions.map((value) => value.$1));

  PlaybackRendition? get initialRendition {
    if (_renditions.isEmpty) return null;
    return _renditions
        .map((value) => value.$1)
        .reduce((a, b) => a.bitrate <= b.bitrate ? a : b);
  }

  /// Retain the complete ciphertext until it passes the size/alignment checks.
  /// The shared budget counts payloads from upstream collection until the local
  /// response finishes. Allocator/native-engine overhead is measured separately.
  Future<_BufferedObject> _read(String object, PlaybackObjectKind kind) async {
    final limit = _limits[kind]!;
    final segments = kind == PlaybackObjectKind.segment
        ? _SegmentBuffer()
        : null;
    final result = segments == null ? BytesBuilder() : null;
    final iterator = StreamIterator(_source.read(object, kind));
    final deadline = _clock.elapsed + const Duration(seconds: 20);
    _reads.add(iterator);
    var held = 0;
    try {
      while (true) {
        final remaining = deadline - _clock.elapsed;
        if (!isOpen) {
          throw const PlaybackFailure(PlaybackProblem.expired);
        }
        if (remaining <= Duration.zero) {
          throw const PlaybackFailure(PlaybackProblem.unavailable);
        }
        if (!await iterator.moveNext().timeout(remaining)) break;
        if (!isOpen) {
          throw const PlaybackFailure(PlaybackProblem.expired);
        }
        final chunk = iterator.current;
        if (chunk.length > limit - held) {
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
        if (chunk.length > _maxBufferedBytes - _bufferedBytes) {
          throw const PlaybackFailure(PlaybackProblem.unavailable);
        }
        held += chunk.length;
        _bufferedBytes += chunk.length;
        // Copy: adapters may reuse or clear their input chunks. Segments
        // stay in bounded slabs rather than requiring a full second buffer.
        if (segments != null) {
          segments.add(chunk);
        } else {
          result!.add(chunk);
        }
      }
      if (!isOpen) {
        throw const PlaybackFailure(PlaybackProblem.expired);
      }
      final chunks = segments?.finish() ?? [result!.takeBytes()];
      return _BufferedObject(chunks, held, () {
        _bufferedBytes -= held;
      });
    } catch (_) {
      _bufferedBytes -= held;
      rethrow;
    } finally {
      _reads.remove(iterator);
      try {
        await iterator.cancel().timeout(const Duration(seconds: 5));
      } catch (_) {
        _fail(PlaybackProblem.unavailable);
      }
    }
  }

  /// Concurrent callers share preparation; revalidation still occurs for
  /// every local object request, including immutable manifests and keys.
  Future<void> prepare() {
    if (!isOpen) {
      return Future.error(const PlaybackFailure(PlaybackProblem.expired));
    }
    return _preparing ??= _prepare();
  }

  Future<void> _prepare() async {
    if (_manifests.containsKey(_entry)) return;
    _BufferedObject? buffer;
    try {
      buffer = await _read(_entry, PlaybackObjectKind.manifest);
      final bytes = buffer.bytes;
      if (!isOpen || bytes.isEmpty) {
        throw const PlaybackFailure(PlaybackProblem.invalidMedia);
      }
      _manifest(_entry, bytes);
    } on PlaybackFailure catch (failure) {
      _fail(failure.problem);
      rethrow;
    } catch (_) {
      _fail(PlaybackProblem.unavailable);
      rethrow;
    } finally {
      buffer?.release();
    }
  }

  Uri renditionEntry(int id) {
    if (!isOpen || id < 0 || id >= _renditions.length) {
      throw const PlaybackFailure(PlaybackProblem.invalidMedia);
    }
    return entry.resolve(_renditions[id].$2);
  }

  static Future<HlsRelay> start(
    PlaybackSource source, {
    String entry = 'master.m3u8',
  }) async {
    if (!_part.hasMatch(entry) ||
        !entry.endsWith('.m3u8') ||
        !DateTime.now().isBefore(source.expiresAt)) {
      throw const PlaybackFailure(PlaybackProblem.invalidMedia);
    }
    final random = Random.secure();
    final capability = base64Url
        .encode(List<int>.generate(32, (_) => random.nextInt(256)))
        .replaceAll('=', '');
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.autoCompress = false;
    server.idleTimeout = const Duration(seconds: 10);
    return HlsRelay._(server, source, capability, entry);
  }

  String _resolve(String parent, String relative) {
    if (relative.isEmpty ||
        relative.length > 256 ||
        relative.startsWith('/') ||
        relative.contains('%') ||
        relative.contains('\\')) {
      throw const PlaybackFailure(PlaybackProblem.invalidMedia);
    }
    final parts = parent.split('/')..removeLast();
    for (final item in relative.split('/')) {
      if (item == '..' && parts.isNotEmpty) {
        parts.removeLast();
      } else if (_part.hasMatch(item)) {
        parts.add(item);
      } else {
        throw const PlaybackFailure(PlaybackProblem.invalidMedia);
      }
    }
    if (parts.isEmpty || parts.length > 5) {
      throw const PlaybackFailure(PlaybackProblem.invalidMedia);
    }
    return parts.join('/');
  }

  void _manifest(String name, Uint8List bytes) {
    final previous = _manifests[name];
    if (previous != null) {
      if (previous.length != bytes.length) {
        throw const PlaybackFailure(PlaybackProblem.invalidMedia);
      }
      for (var index = 0; index < bytes.length; index++) {
        if (previous[index] != bytes[index]) {
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
      }
      return;
    }
    final lines = const LineSplitter().convert(utf8.decode(bytes));
    if (lines.isEmpty || lines.first != '#EXTM3U') {
      throw const PlaybackFailure(PlaybackProblem.invalidMedia);
    }
    final additions = <String, PlaybackObjectKind>{};
    final ivs = <String, String>{};
    String? pendingIv;
    int? bitrate;
    int? height;
    final renditions = <(PlaybackRendition, String)>[];
    void add(String relative, PlaybackObjectKind kind) {
      final resolved = _resolve(name, relative);
      final existing = additions[resolved] ?? _objects[resolved];
      if ((existing != null && existing != kind) || resolved == name) {
        throw const PlaybackFailure(PlaybackProblem.invalidMedia);
      }
      if (additions.containsKey(resolved) && kind != PlaybackObjectKind.key) {
        throw const PlaybackFailure(PlaybackProblem.invalidMedia);
      }
      additions[resolved] = kind;
    }

    var variant = false;
    var segment = false;
    var encrypted = false;
    var master = false;
    var media = false;
    var ended = false;
    final tags = <String>{};
    for (final line in lines.skip(1)) {
      if (line.isEmpty) continue;
      if (ended) throw const PlaybackFailure(PlaybackProblem.invalidMedia);
      if (line.startsWith('#EXT-X-STREAM-INF:')) {
        final attributes = RegExp(
          r'^#EXT-X-STREAM-INF:BANDWIDTH=([1-9][0-9]{0,8})(?:,RESOLUTION=([1-9][0-9]{0,4})x([1-9][0-9]{0,4}))?$',
        ).firstMatch(line);
        if (variant ||
            segment ||
            media ||
            name != _entry ||
            attributes == null ||
            renditions.length >= 12) {
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
        bitrate = int.parse(attributes.group(1)!);
        height = int.tryParse(attributes.group(3) ?? '');
        master = true;
        variant = true;
      } else if (line.startsWith('#EXT-X-KEY:')) {
        final key = RegExp(
          r'^#EXT-X-KEY:METHOD=AES-128,URI="([^"]+)",IV=0x[0-9a-fA-F]{32}$',
        ).firstMatch(line);
        if (key == null || master || variant || segment || encrypted) {
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
        add(key.group(1)!, PlaybackObjectKind.key);
        pendingIv = line.substring(line.length - 32).toLowerCase();
        media = true;
        encrypted = true;
      } else if (line.startsWith('#EXTINF:')) {
        final match = RegExp(
          r'^#EXTINF:([0-9]{1,6}(?:\.[0-9]{1,9})?),$',
        ).firstMatch(line);
        final seconds = double.tryParse(match?.group(1) ?? '');
        if (!encrypted ||
            segment ||
            variant ||
            seconds == null ||
            seconds <= 0 ||
            seconds > 12) {
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
        segment = true;
      } else if (line == '#EXT-X-ENDLIST') {
        if (!media || segment || encrypted) {
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
        ended = true;
      } else if (line.startsWith('#')) {
        final tag = line.split(':').first;
        if (variant ||
            segment ||
            encrypted ||
            !tags.add(tag) ||
            !RegExp(
              r'^#EXT-X-(VERSION:[1-9][0-9]?|TARGETDURATION:([1-9]|1[0-2])|MEDIA-SEQUENCE:0|PLAYLIST-TYPE:VOD|INDEPENDENT-SEGMENTS)$',
            ).hasMatch(line)) {
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
        if (master &&
            tag != '#EXT-X-VERSION' &&
            tag != '#EXT-X-INDEPENDENT-SEGMENTS') {
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
      } else if (variant && line.endsWith('.m3u8')) {
        add(line, PlaybackObjectKind.manifest);
        renditions.add((
          PlaybackRendition(
            id: renditions.length,
            bitrate: bitrate!,
            height: height,
          ),
          _resolve(name, line),
        ));
        variant = false;
      } else if (segment && line.endsWith('.ts')) {
        add(line, PlaybackObjectKind.segment);
        final iv = pendingIv!;
        final object = _resolve(name, line);
        if (_ivs.containsKey(iv) || ivs.containsKey(iv)) {
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
        ivs[iv] = object;
        pendingIv = null;
        segment = false;
        encrypted = false;
      } else {
        throw const PlaybackFailure(PlaybackProblem.invalidMedia);
      }
    }
    if (variant ||
        segment ||
        encrypted ||
        (media && !ended) ||
        additions.isEmpty ||
        _objects.length + additions.length > 100000 ||
        _manifests.length >= 16 ||
        _manifests.values.fold<int>(0, (sum, data) => sum + data.length) +
                bytes.length >
            8 * 1024 * 1024) {
      throw const PlaybackFailure(PlaybackProblem.invalidMedia);
    }
    final source = _source;
    if (master && source is OfflineAuthorizedPlaybackSource) {
      final selected = renditions.where(
        (value) => value.$2 == source.renditionManifest,
      );
      if (selected.length != 1) {
        throw const PlaybackFailure(PlaybackProblem.invalidMedia);
      }
      final choice = selected.single;
      _renditions.add((
        PlaybackRendition(
          id: 0,
          bitrate: choice.$1.bitrate,
          height: choice.$1.height,
        ),
        choice.$2,
      ));
      additions.removeWhere(
        (object, kind) =>
            kind == PlaybackObjectKind.manifest && object != choice.$2,
      );
    } else if (master) {
      _renditions.addAll(renditions);
    }
    _objects.addAll(additions);
    _ivs.addAll(ivs);
    _manifests[name] = Uint8List.fromList(bytes);
  }

  Future<void> _serve(HttpRequest request) async {
    final response = request.response;
    response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    response.headers.set('X-Content-Type-Options', 'nosniff');
    var admitted = false;
    PlaybackProblem? failure;
    _BufferedObject? buffer;
    try {
      final parts = request.uri.pathSegments;
      if (!isOpen ||
          request.method != 'GET' ||
          request.headers.value(HttpHeaders.hostHeader) !=
              '127.0.0.1:${_server.port}' ||
          request.headers.value('origin') != null ||
          request.uri.hasQuery ||
          request.uri.hasFragment ||
          parts.length < 2 ||
          parts.first != _capability ||
          parts.skip(1).any((part) => !_part.hasMatch(part)) ||
          _active >= 4) {
        response.statusCode = HttpStatus.forbidden;
        return;
      }
      final object = parts.skip(1).join('/');
      final kind = _objects[object];
      if (kind == null) {
        response.statusCode = HttpStatus.notFound;
        return;
      }
      _active++;
      admitted = true;
      // The port receives only a validated relative name and object type.
      // No client headers, ranges, redirects or arbitrary target addresses.
      final started = _clock.elapsed;
      final bandwidthEpoch = _bandwidthEpoch;
      buffer = await _read(object, kind);
      final length = buffer.length;
      if (!isOpen ||
          length == 0 ||
          length > _limits[kind]! ||
          (kind == PlaybackObjectKind.segment && length % 16 != 0) ||
          (kind == PlaybackObjectKind.key && length != 16)) {
        throw const PlaybackFailure(PlaybackProblem.invalidMedia);
      }
      if (kind == PlaybackObjectKind.manifest) {
        _manifest(object, buffer.bytes);
      }
      if (kind == PlaybackObjectKind.segment) {
        _sample(object, length, _clock.elapsed - started, bandwidthEpoch);
      }
      response.headers.contentType = ContentType.parse(switch (kind) {
        PlaybackObjectKind.manifest => 'application/vnd.apple.mpegurl',
        PlaybackObjectKind.segment => 'video/mp2t',
        PlaybackObjectKind.key => 'application/octet-stream',
      });
      response.contentLength = length;
      for (final chunk in buffer.chunks) {
        response.add(chunk);
      }
    } on PlaybackFailure catch (error) {
      if (admitted) failure = error.problem;
      _reject(
        response,
        admitted ? HttpStatus.serviceUnavailable : HttpStatus.forbidden,
      );
    } catch (_) {
      if (admitted) failure = PlaybackProblem.unavailable;
      _reject(
        response,
        admitted ? HttpStatus.serviceUnavailable : HttpStatus.forbidden,
      );
    } finally {
      if (failure != null && !_closed) {
        // Revoke the visible session before waiting on a native socket.
        _closed = true;
        _failures.add(failure);
      }
      try {
        await response.close().timeout(const Duration(seconds: 10));
      } on TimeoutException {
        // A stalled native consumer must not retain buffers indefinitely.
        if (admitted) _fail(PlaybackProblem.unavailable);
      } catch (_) {
        // A cancelled native request has no user-visible diagnostic body.
      } finally {
        buffer?.release();
        if (admitted) _active--;
        if (failure != null) unawaited(close());
      }
    }
  }

  void _reject(HttpResponse response, int status) {
    try {
      response.statusCode = status;
    } catch (_) {
      // The response may already have been committed to a cancelled socket.
    }
  }

  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    _closed = true;
    _objects.clear();
    _manifests.clear();
    _ivs.clear();
    _renditions.clear();
    _samples.clear();
    _sampledSegments.clear();
    // Close the listening socket and authority without waiting for one
    // potentially stalled subscription or upstream cancellation first.
    try {
      await Future.wait<void>([
        Future<void>.sync(_invalidations.cancel),
        Future<void>.sync(_requests.cancel),
        Future<void>.sync(() async {
          await _server.close(force: true);
        }),
        for (final read in _reads.toList()) Future<void>.sync(read.cancel),
        Future<void>.sync(_source.close),
      ]);
    } finally {
      unawaited(_failures.close());
    }
  }
}

/// A segment is fully collected and checked before any response bytes.
/// Fixed-size slabs bound allocation count even for tiny upstream chunks.
/// At most one partially used 64 KiB slab per admitted segment is extra
/// to the existing shared payload budget; socket/native copies are separate.
final class _SegmentBuffer {
  static const _slabSize = 64 * 1024;
  final _chunks = <Uint8List>[];
  int _length = 0;

  void add(List<int> data) {
    var start = 0;
    while (start < data.length) {
      final offset = _length % _slabSize;
      if (offset == 0) _chunks.add(Uint8List(_slabSize));
      final count = min(_slabSize - offset, data.length - start);
      _chunks.last.setRange(offset, offset + count, data, start);
      _length += count;
      start += count;
    }
  }

  List<Uint8List> finish() {
    final remainder = _length % _slabSize;
    if (remainder != 0) {
      _chunks[_chunks.length - 1] = Uint8List.sublistView(
        _chunks.last,
        0,
        remainder,
      );
    }
    return _chunks;
  }
}

/// An idempotent accounting lease; never stores data beyond a single read.
final class _BufferedObject {
  _BufferedObject(this.chunks, this.length, this._onRelease);
  final List<Uint8List> chunks;
  final int length;
  // Only manifests/keys need contiguous bytes; never coalesce a segment.
  Uint8List get bytes => chunks.single;
  final void Function() _onRelease;
  bool _released = false;

  void release() {
    if (_released) return;
    _released = true;
    _onRelease();
  }
}
