import 'dart:async';

import '../../library/domain/library.dart';
import '../domain/offline.dart';
import 'offline_store.dart';

/// A single serialized queue. Resume re-verifies the grant and hashes before
/// fetching missing objects; nothing becomes playable until all are verified.
final class OfflineDownloads {
  OfflineDownloads(this.authority, this.store) {
    _invalidations = authority.invalidations.listen((binding) {
      unawaited(remove(binding).catchError((Object _) {}));
    });
  }

  final OfflineAuthority authority;
  final OfflineStore store;
  final _states = <OfflineBinding, DownloadState>{};
  final _changes = StreamController<List<DownloadState>>.broadcast();
  final _paused = <OfflineBinding>{};
  late final StreamSubscription<OfflineBinding> _invalidations;
  Future<void>? _worker;
  bool _closed = false;

  List<DownloadState> get states => List.unmodifiable(_states.values);
  Stream<List<DownloadState>> get changes => _changes.stream;

  void _publish(DownloadState state) {
    if (_closed) return;
    _states[state.package.binding] = state;
    _changes.add(states);
  }

  Future<OfflinePackage> _verified(OfflineBinding binding) async {
    final package = await authority.verify(binding);
    if (package.binding != binding) {
      throw const OfflineFailure(OfflineProblem.denied);
    }
    final now = await authority.trustedNow();
    if (!now.isBefore(package.expiresAt)) {
      throw const OfflineFailure(OfflineProblem.expired);
    }
    return package;
  }

  Future<void> restore() async {
    if (_closed || _worker != null) {
      throw const OfflineFailure(OfflineProblem.unavailable);
    }
    await store.recover();
    for (final entry in await authority.listVerified()) {
      try {
        final package = await _verified(entry.binding);
        final bytes = await store.verifiedBytes(package);
        _publish(
          DownloadState(
            package,
            bytes == package.totalBytes
                ? DownloadStage.complete
                : DownloadStage.paused,
            received: bytes,
          ),
        );
      } on OfflineFailure catch (failure) {
        _publish(DownloadState(entry, DownloadStage.failed, problem: failure.problem));
      }
    }
  }

  Future<void> enqueue(LessonRef lesson, String rendition) async {
    if (_closed) throw const OfflineFailure(OfflineProblem.unavailable);
    final grant = await authority.authorizeDownload(lesson, rendition);
    if (_closed ||
        grant.binding.lesson != lesson ||
        grant.binding.rendition != rendition) {
      throw const OfflineFailure(OfflineProblem.denied);
    }
    final package = await _verified(grant.binding);
    if (_closed) throw const OfflineFailure(OfflineProblem.unavailable);
    final existing = _states[package.binding];
    if (existing?.stage == DownloadStage.downloading ||
        existing?.stage == DownloadStage.queued ||
        existing?.stage == DownloadStage.complete) {
      return;
    }
    _paused.remove(package.binding);
    _publish(DownloadState(package, DownloadStage.queued));
    _start();
  }

  void pause(OfflineBinding binding) {
    final state = _states[binding];
    if (state == null ||
        (state.stage != DownloadStage.queued &&
            state.stage != DownloadStage.downloading)) {
      return;
    }
    _paused.add(binding);
    _publish(DownloadState(state.package, DownloadStage.paused, received: state.received));
  }

  Future<void> resume(OfflineBinding binding) async {
    final state = _states[binding];
    if (_closed || state == null ||
        (state.stage != DownloadStage.paused && state.stage != DownloadStage.failed)) {
      return;
    }
    // A previous paused stream must be fully cancelled before rescheduling.
    await _worker;
    final package = await _verified(binding);
    if (_closed || !_states.containsKey(binding)) return;
    _paused.remove(binding);
    _publish(DownloadState(package, DownloadStage.queued));
    _start();
  }

  void _start() {
    _worker ??= _run().whenComplete(() {
      _worker = null;
      if (!_closed && _states.values.any((state) => state.stage == DownloadStage.queued)) {
        _start();
      }
    });
  }

  Future<void> waitForIdle() async {
    while (_worker != null) {
      await _worker;
    }
  }

  Future<void> _run() async {
    while (!_closed) {
      final pending = _states.values.where(
        (state) => state.stage == DownloadStage.queued,
      );
      if (pending.isEmpty) return;
      final entry = pending.first;
      final binding = entry.package.binding;
      var package = entry.package;
      var received = 0;
      bool cancelled() => _closed || _paused.contains(binding);
      try {
        package = await _verified(binding);
        received = await store.verifiedBytes(package);
        if (cancelled()) throw const OfflineFailure(OfflineProblem.cancelled);
        _publish(DownloadState(package, DownloadStage.downloading, received: received));
        if (await store.usage() + package.totalBytes - received > store.quotaBytes) {
          throw const OfflineFailure(OfflineProblem.quota);
        }
        received = 0;
        for (final object in package.objects) {
          if (cancelled()) throw const OfflineFailure(OfflineProblem.cancelled);
          final fresh = await _verified(binding);
          if (!_sameInventory(package, fresh)) {
            throw const OfflineFailure(OfflineProblem.corrupt);
          }
          await store.write(
            package,
            object,
            () => authority.fetch(fresh, object),
            cancelled: cancelled,
          );
          received += object.bytes;
          if (!cancelled()) {
            _publish(DownloadState(package, DownloadStage.downloading, received: received));
          }
        }
        await _verified(binding);
        if (cancelled()) throw const OfflineFailure(OfflineProblem.cancelled);
        _publish(DownloadState(package, DownloadStage.complete, received: received));
      } on OfflineFailure catch (failure) {
        _publish(DownloadState(
          package,
          failure.problem == OfflineProblem.cancelled
              ? DownloadStage.paused
              : DownloadStage.failed,
          received: received,
          problem: failure.problem,
        ));
      } catch (_) {
        _publish(DownloadState(package, DownloadStage.failed, received: received, problem: OfflineProblem.unavailable));
      }
    }
  }

  bool _sameInventory(OfflinePackage a, OfflinePackage b) {
    if (a.binding != b.binding || a.entry != b.entry ||
        a.objects.length != b.objects.length) return false;
    for (var index = 0; index < a.objects.length; index++) {
      final x = a.objects[index];
      final y = b.objects[index];
      if (x.name != y.name || x.bytes != y.bytes ||
          x.digest != y.digest || x.kind != y.kind) return false;
    }
    return true;
  }

  Future<void> remove(OfflineBinding binding) async {
    _paused.add(binding);
    pause(binding);
    await waitForIdle();
    await authority.revoke(binding);
    await store.remove(binding);
    _states.remove(binding);
    _paused.remove(binding);
    if (!_closed) _changes.add(states);
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _invalidations.cancel();
    await waitForIdle();
    await _changes.close();
  }
}
