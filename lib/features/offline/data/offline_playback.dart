import 'dart:async';
import 'dart:typed_data';

import '../../library/domain/library.dart';
import '../../player/domain/playback.dart';
import '../../player/domain/video_playback.dart';
import '../domain/offline.dart';
import 'offline_store.dart';

PlaybackProblem _problem(OfflineProblem problem) => switch (problem) {
  OfflineProblem.denied => PlaybackProblem.denied,
  OfflineProblem.expired => PlaybackProblem.expired,
  OfflineProblem.corrupt => PlaybackProblem.invalidMedia,
  _ => PlaybackProblem.unavailable,
};

/// Route-scoped access for the exact selected downloaded generation/quality.
/// It is not a fallback from an unsuccessful online request.
final class StoredPlaybackAccess implements OfflinePlaybackAccess {
  const StoredPlaybackAccess(this.authority, this.store, this.binding);

  final OfflineAuthority authority;
  final OfflineStore store;
  final OfflineBinding binding;

  @override
  Future<OfflineVideoSession> authorizeOffline(LessonRef lesson) async {
    if (!validOfflineBinding(binding) || lesson != binding.lesson) {
      throw const PlaybackFailure(PlaybackProblem.denied);
    }
    _StoredPlaybackSource? source;
    try {
      final package = await authority.verify(binding);
      if (package.binding != binding) {
        throw const OfflineFailure(OfflineProblem.denied);
      }
      source = _StoredPlaybackSource(authority, store, package);
      await source.check();
      if (await store.verifiedBytes(package) != package.totalBytes) {
        throw const OfflineFailure(OfflineProblem.corrupt);
      }
      await source.check();
      return OfflineVideoSession(
        lesson: binding.lesson,
        title: package.title,
        source: source,
      );
    } on OfflineFailure catch (failure) {
      await source?.close();
      throw PlaybackFailure(_problem(failure.problem));
    } catch (_) {
      await source?.close();
      rethrow;
    }
  }
}

final class _StoredPlaybackSource implements OfflineAuthorizedPlaybackSource {
  _StoredPlaybackSource(this._authority, this._store, this._package) {
    _objects = {for (final object in _package.objects) object.name: object};
    _subscription = _authority.invalidations.listen(
      (binding) {
        if (binding == _package.binding) _invalidate(PlaybackProblem.denied);
      },
      onError: (Object _) => _invalidate(PlaybackProblem.unavailable),
      onDone: () => _invalidate(PlaybackProblem.unavailable),
    );
  }

  final OfflineAuthority _authority;
  final OfflineStore _store;
  final OfflinePackage _package;
  late final Map<String, OfflineObject> _objects;
  final _events = StreamController<PlaybackProblem>.broadcast();
  late final StreamSubscription<OfflineBinding> _subscription;
  bool _closed = false;
  PlaybackProblem? _invalid;
  Future<void>? _closing;

  @override
  DateTime get expiresAt => _package.expiresAt;
  @override
  String get watermark => _package.watermark;
  @override
  String get entryName => _package.entry;
  @override
  String get renditionManifest => _package.renditionManifest;
  @override
  Stream<PlaybackProblem> get invalidations => _events.stream;

  void _invalidate(PlaybackProblem problem) {
    if (_closed || _invalid != null) return;
    _invalid = problem;
    _events.add(problem);
  }

  void _ensureOpen() {
    if (_closed || _invalid != null) {
      throw PlaybackFailure(_invalid ?? PlaybackProblem.unavailable);
    }
  }

  @override
  Future<void> check() async {
    _ensureOpen();
    try {
      final fresh = await _authority.verify(_package.binding);
      final now = await _authority.trustedNow();
      if (fresh.binding != _package.binding) {
        throw const OfflineFailure(OfflineProblem.denied);
      }
      if (!now.isBefore(expiresAt) ||
          !now.isBefore(fresh.expiresAt) ||
          fresh.expiresAt.difference(now) > const Duration(hours: 24)) {
        throw const OfflineFailure(OfflineProblem.expired);
      }
      if (fresh.entry != entryName ||
          fresh.renditionManifest != renditionManifest ||
          fresh.watermark != watermark ||
          fresh.objects.length != _objects.length ||
          fresh.objects.any((object) {
            final old = _objects[object.name];
            return old == null ||
                old.digest != object.digest ||
                old.bytes != object.bytes ||
                old.kind != object.kind;
          })) {
        throw const OfflineFailure(OfflineProblem.corrupt);
      }
      _ensureOpen();
    } on OfflineFailure catch (failure) {
      final problem = _problem(failure.problem);
      _invalidate(problem);
      throw PlaybackFailure(problem);
    } catch (_) {
      _invalidate(PlaybackProblem.unavailable);
      rethrow;
    }
  }

  @override
  Future<void> renew() async {
    // Never extend a disconnected lease or substitute an online grant.
    throw const PlaybackFailure(PlaybackProblem.expired);
  }

  @override
  Stream<List<int>> read(String object, PlaybackObjectKind kind) async* {
    await check();
    if (!validObjectName(object)) {
      throw const PlaybackFailure(PlaybackProblem.invalidMedia);
    }
    if (kind == PlaybackObjectKind.key) {
      final bytes = Uint8List.fromList(
        await _authority.unsealKey(_package.binding, object),
      );
      try {
        await check();
        if (bytes.length != 16) {
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
        yield bytes;
      } finally {
        bytes.fillRange(0, bytes.length, 0);
      }
      return;
    }
    final entry = _objects[object];
    if (entry == null || entry.kind != kind) {
      throw const PlaybackFailure(PlaybackProblem.denied);
    }
    final bytes = await _store.read(_package.binding, entry);
    if (bytes == null) {
      throw const PlaybackFailure(PlaybackProblem.invalidMedia);
    }
    await check();
    // Ciphertext/manifest only; HLS relay applies its existing parser.
    yield bytes;
  }

  @override
  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    _closed = true;
    await _subscription.cancel();
    unawaited(_events.close());
  }
}
