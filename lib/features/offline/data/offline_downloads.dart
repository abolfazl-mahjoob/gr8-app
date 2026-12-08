import 'dart:async';

import '../../library/domain/library.dart';
import '../domain/offline.dart';
import 'offline_store.dart';

/// A single serialized queue. Resume re-verifies the grant and hashes before
/// fetching missing objects; nothing becomes playable until all are verified.
final class OfflineDownloads {
  OfflineDownloads(this.authority, this.store) {
    _invalidations = authority.invalidations.listen((binding) {
      if (!available) return;
      unawaited(_remove(binding, revoke: false).catchError((Object _) {}));
    });
  }

  final OfflineAuthority authority;
  final OfflineStore store;
  final _states = <OfflineBinding, DownloadState>{};
  final _changes = StreamController<List<DownloadState>>.broadcast();
  final _paused = <OfflineBinding>{};
  final _cancellations = <OfflineBinding, DownloadCancellation>{};
  final _removing = <OfflineBinding, Future<void>>{};
  Future<void>? _restoring;
  bool _restored = false;
  late final StreamSubscription<OfflineBinding> _invalidations;
  Future<void>? _worker;
  bool _closed = false;
  bool _locked = false;
  Future<void>? _locking;

  bool get available => !_closed && !_locked;

  List<DownloadState> get states =>
      available ? List.unmodifiable(_states.values) : const [];
  Stream<List<DownloadState>> get changes => _changes.stream;

  void _publish(DownloadState state) {
    if (!available || _removing.containsKey(state.package.binding)) return;
    _states[state.package.binding] = state;
    _changes.add(states);
  }

  Future<OfflinePackage> _verified(OfflineBinding binding) async {
    final package = await authority.verify(binding);
    if (package.binding != binding) {
      throw const OfflineFailure(OfflineProblem.denied);
    }
    final now = await authority.trustedNow();
    if (!now.isBefore(package.expiresAt) ||
        package.expiresAt.difference(now) > const Duration(hours: 24)) {
      throw const OfflineFailure(OfflineProblem.expired);
    }
    return package;
  }

  Future<void> restore() {
    if (!available) {
      return Future.error(const OfflineFailure(OfflineProblem.denied));
    }
    if (_restored) return Future.value();
    return _restoring ??= _restore().whenComplete(() {
      _restoring = null;
    });
  }

  Future<void> _restore() async {
    if (!available || _worker != null) {
      throw const OfflineFailure(OfflineProblem.unavailable);
    }
    await store.recover();
    final entries = await authority.listVerified();
    final retained = <OfflineBinding>{};
    for (final entry in entries) {
      retained.add(entry.binding);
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
        if (failure.problem == OfflineProblem.expired ||
            failure.problem == OfflineProblem.denied) {
          retained.remove(entry.binding);
        } else {
          _publish(
            DownloadState(
              entry,
              DownloadStage.failed,
              problem: failure.problem,
            ),
          );
        }
      }
    }
    if (!available) return;
    await store.prune(retained);
    _restored = true;
  }

  Future<List<OfflineOption>> options(LessonRef lesson) async {
    if (!available) throw const OfflineFailure(OfflineProblem.denied);
    final values = await authority.options(lesson);
    if (!available) throw const OfflineFailure(OfflineProblem.denied);
    if (values.length > 12 ||
        values.map((value) => value.id).toSet().length != values.length ||
        values.any(
          (value) =>
              value.id.isEmpty ||
              value.id.length > 200 ||
              value.label.trim().isEmpty ||
              value.label.length > 80 ||
              value.bytes <= 0,
        )) {
      throw const OfflineFailure(OfflineProblem.corrupt);
    }
    return List.unmodifiable(values);
  }

  Future<void> enqueue(LessonRef lesson, String rendition) async {
    if (!available) throw const OfflineFailure(OfflineProblem.unavailable);
    await restore();
    final grant = await authority.authorizeDownload(lesson, rendition);
    if (!available ||
        grant.binding.lesson != lesson ||
        grant.binding.rendition != rendition) {
      throw const OfflineFailure(OfflineProblem.denied);
    }
    final package = await _verified(grant.binding);
    if (!available) throw const OfflineFailure(OfflineProblem.unavailable);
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
    _cancellations[binding]?.cancel();
    _publish(
      DownloadState(
        state.package,
        DownloadStage.paused,
        received: state.received,
      ),
    );
  }

  Future<void> resume(OfflineBinding binding) async {
    final state = _states[binding];
    if (!available ||
        state == null ||
        (state.stage != DownloadStage.paused &&
            state.stage != DownloadStage.failed)) {
      return;
    }
    // A previous paused stream must be fully cancelled before rescheduling.
    await waitForIdle();
    if (_removing.containsKey(binding)) {
      return;
    }
    final package = await _verified(binding);
    if (!available || !_states.containsKey(binding)) return;
    _paused.remove(binding);
    _publish(DownloadState(package, DownloadStage.queued));
    _start();
  }

  void _start() {
    _worker ??= _run().whenComplete(() {
      _worker = null;
      if (available &&
          _states.values.any((state) => state.stage == DownloadStage.queued)) {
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
    while (available) {
      final pending = _states.values.where(
        (state) => state.stage == DownloadStage.queued,
      );
      if (pending.isEmpty) return;
      final entry = pending.first;
      final binding = entry.package.binding;
      var package = entry.package;
      var received = 0;
      final cancellation = DownloadCancellation();
      _cancellations[binding] = cancellation;
      bool cancelled() =>
          !available || _paused.contains(binding) || cancellation.cancelled;
      try {
        package = await _verified(binding);
        final verified = await store.verifiedObjects(package, repair: true);
        received = package.objects
            .where((object) => verified.contains(object.name))
            .fold<int>(0, (total, object) => total + object.bytes);
        if (cancelled()) throw const OfflineFailure(OfflineProblem.cancelled);
        _publish(
          DownloadState(package, DownloadStage.downloading, received: received),
        );
        if ((await store.usage(refresh: true)) + package.totalBytes - received >
            store.quotaBytes) {
          throw const OfflineFailure(OfflineProblem.quota);
        }
        for (final object in package.objects) {
          if (verified.contains(object.name)) continue;
          if (cancelled()) throw const OfflineFailure(OfflineProblem.cancelled);
          final fresh = await _verified(binding);
          if (!_sameInventory(package, fresh)) {
            throw const OfflineFailure(OfflineProblem.corrupt);
          }
          await store.write(
            package,
            object,
            () => authority.fetch(fresh, object),
            cancellation: cancellation,
          );
          received += object.bytes;
          if (!cancelled()) {
            _publish(
              DownloadState(
                package,
                DownloadStage.downloading,
                received: received,
              ),
            );
          }
        }
        final finalGrant = await _verified(binding);
        if (!_sameInventory(package, finalGrant)) {
          throw const OfflineFailure(OfflineProblem.corrupt);
        }
        package = finalGrant;
        if (cancelled()) throw const OfflineFailure(OfflineProblem.cancelled);
        _publish(
          DownloadState(package, DownloadStage.complete, received: received),
        );
      } on OfflineFailure catch (failure) {
        _publish(
          DownloadState(
            package,
            failure.problem == OfflineProblem.cancelled
                ? DownloadStage.paused
                : DownloadStage.failed,
            received: received,
            problem: failure.problem,
          ),
        );
      } catch (_) {
        _publish(
          DownloadState(
            package,
            DownloadStage.failed,
            received: received,
            problem: OfflineProblem.unavailable,
          ),
        );
      } finally {
        _cancellations.remove(binding);
      }
    }
  }

  bool _sameInventory(OfflinePackage a, OfflinePackage b) {
    if (a.binding != b.binding ||
        a.entry != b.entry ||
        a.objects.length != b.objects.length) {
      return false;
    }
    for (var index = 0; index < a.objects.length; index++) {
      final x = a.objects[index];
      final y = b.objects[index];
      if (x.name != y.name ||
          x.bytes != y.bytes ||
          x.digest != y.digest ||
          x.kind != y.kind) {
        return false;
      }
    }
    return true;
  }

  Future<void> renew(OfflineBinding binding) async {
    final state = _states[binding];
    if (_closed ||
        state == null ||
        state.stage == DownloadStage.downloading ||
        state.stage == DownloadStage.queued ||
        _removing.containsKey(binding)) {
      return;
    }
    await authority.renew(binding);
    final package = await _verified(binding);
    if (!_sameInventory(state.package, package)) {
      throw const OfflineFailure(OfflineProblem.corrupt);
    }
    if (_removing.containsKey(binding)) return;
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
  }

  Future<void> remove(OfflineBinding binding) => _remove(binding, revoke: true);

  Future<void> _remove(OfflineBinding binding, {required bool revoke}) {
    final existing = _removing[binding];
    if (existing != null) return existing;
    if (!available) return Future<void>.value();
    final operation = _delete(binding, revoke: revoke);
    _removing[binding] = operation;
    return operation.whenComplete(() {
      _removing.remove(binding);
    });
  }

  Future<void> _delete(OfflineBinding binding, {required bool revoke}) async {
    pause(binding);
    _paused.add(binding);
    _cancellations[binding]?.cancel();
    // Invalidation events must not call revoke again. Restore owns the
    // initial directory scan/prune, so deletion must not race it.
    try {
      await _restoring;
    } catch (_) {
      // Explicit deletion still proceeds if catalog restoration failed.
    }
    await waitForIdle();
    if (revoke) await authority.revoke(binding);
    await store.remove(binding);
    _states.remove(binding);
    _paused.remove(binding);
    if (available) _changes.add(states);
  }

  /// Terminal for this account/device instance. A new authenticated account
  /// requires a newly provisioned authority and private root.
  Future<void> lockSession() => _locking ??= _lockSession();

  Future<void> _lockSession() async {
    _locked = true;
    for (final cancellation in _cancellations.values) {
      cancellation.cancel();
    }
    _states.clear();
    if (!_closed) _changes.add(const []);
    try {
      await authority.lockLocalSession();
    } finally {
      try {
        await _restoring;
      } catch (_) {
        // A failed catalog read must not prevent local logout cleanup.
      }
      await waitForIdle();
      // The lock is terminal: no new invalidation removal can start. Wait
      // for deletions already admitted before pruning the account root.
      for (final removal in _removing.values.toList()) {
        try {
          await removal;
        } catch (_) {
          // The final prune must still remove any residual ciphertext.
        }
      }
      await store.prune(const {});
    }
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    for (final cancellation in _cancellations.values) {
      cancellation.cancel();
    }
    await _invalidations.cancel();
    try {
      await _locking;
    } catch (_) {
      // A locked instance is never reused even when cleanup failed.
    }
    await waitForIdle();
    for (final removal in _removing.values.toList()) {
      try {
        await removal;
      } catch (_) {
        // Closing the queue cannot revive a failed removal.
      }
    }
    await _changes.close();
  }
}
