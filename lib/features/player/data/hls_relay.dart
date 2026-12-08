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
  final _reads = <StreamIterator<List<int>>>{};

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

  void _sample(String object, int bytes, Duration elapsed) {
    // Repeated engine requests are not independent bandwidth evidence.
    if (!_sampledSegments.add(object)) return;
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

  /// Buffer at most one validated object, with a total deadline. The
  /// adapter owns streaming network IO and must cancel on subscription close.
  Future<Uint8List> _read(String object, PlaybackObjectKind kind) async {
    final limit = _limits[kind]!;
    final result = BytesBuilder();
    final iterator = StreamIterator(_source.read(object, kind));
    final deadline = _clock.elapsed + const Duration(seconds: 20);
    _reads.add(iterator);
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
        final chunk = iterator.current;
        if (chunk.length > limit - result.length) {
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
        result.add(chunk);
      }
      if (!isOpen) {
        throw const PlaybackFailure(PlaybackProblem.expired);
      }
      return result.takeBytes();
    } finally {
      _reads.remove(iterator);
      await iterator.cancel();
    }
  }

  /// Validate the authorized master before opening the lowest rendition.
  /// No extra grant or unvalidated upstream address is involved.
  Future<void> prepare() async {
    if (!isOpen) {
      throw const PlaybackFailure(PlaybackProblem.expired);
    }
    if (_manifests.containsKey(_entry)) return;
    final bytes = await _read(_entry, PlaybackObjectKind.manifest);
    if (!isOpen ||
        bytes.isEmpty ||
        bytes.length > _limits[PlaybackObjectKind.manifest]!) {
      throw const PlaybackFailure(PlaybackProblem.invalidMedia);
    }
    _manifest(_entry, bytes);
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
        if (!encrypted || segment || variant) {
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
        segment = true;
      } else if (line == '#EXT-X-ENDLIST') {
        if (!media || segment || encrypted) {
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
        ended = true;
      } else if (line.startsWith('#')) {
        if (!RegExp(
          r'^#EXT-X-(VERSION:[0-9]+|TARGETDURATION:[0-9]+|MEDIA-SEQUENCE:[0-9]+|PLAYLIST-TYPE:VOD|INDEPENDENT-SEGMENTS|ENDLIST)$',
        ).hasMatch(line)) {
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
      final bytes = await _read(object, kind);
      if (!isOpen ||
          bytes.isEmpty ||
          bytes.length > _limits[kind]! ||
          (kind == PlaybackObjectKind.segment && bytes.length % 16 != 0) ||
          (kind == PlaybackObjectKind.key && bytes.length != 16)) {
        throw const PlaybackFailure(PlaybackProblem.invalidMedia);
      }
      if (kind == PlaybackObjectKind.manifest) _manifest(object, bytes);
      if (kind == PlaybackObjectKind.segment) {
        _sample(object, bytes.length, _clock.elapsed - started);
      }
      response.headers.contentType = ContentType.parse(switch (kind) {
        PlaybackObjectKind.manifest => 'application/vnd.apple.mpegurl',
        PlaybackObjectKind.segment => 'video/mp2t',
        PlaybackObjectKind.key => 'application/octet-stream',
      });
      response.contentLength = bytes.length;
      response.add(bytes);
    } on PlaybackFailure catch (error) {
      failure = error.problem;
      response.statusCode = HttpStatus.serviceUnavailable;
    } catch (_) {
      failure = PlaybackProblem.unavailable;
      response.statusCode = HttpStatus.serviceUnavailable;
    } finally {
      if (failure != null && !_closed) {
        // Revoke the visible session before waiting on a native socket.
        _closed = true;
        _failures.add(failure);
      }
      try {
        await response.close();
      } catch (_) {
        // A cancelled native request has no user-visible diagnostic body.
      } finally {
        if (admitted) _active--;
        if (failure != null) unawaited(close());
      }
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
    await _invalidations.cancel();
    await _requests.cancel();
    await _server.close(force: true);
    try {
      await Future.wait([
        for (final read in _reads.toList()) read.cancel(),
        _source.close(),
      ]);
    } finally {
      unawaited(_failures.close());
    }
  }
}
