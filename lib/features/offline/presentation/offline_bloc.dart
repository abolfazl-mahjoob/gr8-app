import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../library/domain/library.dart';
import '../data/offline_downloads.dart';
import '../domain/offline.dart';

enum DownloadFilter { all, ready, active, attention }

final class OfflineViewState {
  const OfflineViewState({
    this.downloads = const [],
    this.options = const [],
    this.used,
    this.trustedTime,
    this.available = true,
    this.busy = true,
    this.filter = DownloadFilter.all,
    this.problem,
  });

  final List<DownloadState> downloads;
  final List<OfflineOption> options;
  final int? used;
  final DateTime? trustedTime;
  final bool available;
  final bool busy;
  final DownloadFilter filter;
  final OfflineProblem? problem;

  bool validLease(DownloadState entry) {
    final now = trustedTime;
    return available &&
        now != null &&
        now.isBefore(entry.package.expiresAt) &&
        entry.package.expiresAt.difference(now) <= const Duration(hours: 24);
  }

  bool ready(DownloadState entry) =>
      entry.stage == DownloadStage.complete && validLease(entry);

  bool matches(DownloadState entry) => switch (filter) {
    DownloadFilter.all => true,
    DownloadFilter.ready => ready(entry),
    DownloadFilter.active =>
      entry.stage == DownloadStage.queued ||
          entry.stage == DownloadStage.downloading,
    DownloadFilter.attention =>
      !ready(entry) &&
          entry.stage != DownloadStage.queued &&
          entry.stage != DownloadStage.downloading,
  };
}

/// Page-scoped view state; the serialized queue survives navigation.
/// A UI clock sample never grants playback: the authority re-verifies at
/// admission and on each protected object/command.
final class OfflineBloc extends Cubit<OfflineViewState> {
  OfflineBloc(this.downloads, this.lesson) : super(const OfflineViewState()) {
    _subscription = downloads.changes.listen((_) => _emit());
    _clockTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => unawaited(refreshTrustedTime()),
    );
  }

  final OfflineDownloads downloads;
  final LessonRef? lesson;
  late final StreamSubscription<List<DownloadState>> _subscription;
  late final Timer _clockTimer;
  bool _command = false;
  bool _readingClock = false;
  bool _closing = false;
  DateTime? _trustedTime;
  final _sampleAge = Stopwatch();
  List<OfflineOption> _options = const [];
  OfflineProblem? _problem;
  DownloadFilter _filter = DownloadFilter.all;

  void _emit() {
    if (isClosed || _closing) return;
    final available = downloads.available;
    if (!available) {
      _options = const [];
      _trustedTime = null;
    }
    emit(
      OfflineViewState(
        downloads: downloads.states,
        options: available ? _options : const [],
        used: available ? downloads.store.cachedUsage : null,
        trustedTime: _sampleAge.elapsed <= const Duration(seconds: 20)
            ? _trustedTime
            : null,
        available: available,
        busy: _command,
        filter: _filter,
        problem: available ? _problem : OfflineProblem.denied,
      ),
    );
  }

  Future<void> refreshTrustedTime() async {
    if (isClosed || _closing || _readingClock) return;
    if (!downloads.available) {
      _emit();
      return;
    }
    _readingClock = true;
    try {
      final time = await downloads.authority.trustedNow().timeout(
        const Duration(seconds: 5),
      );
      _trustedTime = downloads.available ? time : null;
      _sampleAge
        ..reset()
        ..start();
    } catch (_) {
      _trustedTime = null;
    } finally {
      _readingClock = false;
      _emit();
    }
  }

  void selectFilter(DownloadFilter filter) {
    _filter = filter;
    _emit();
  }

  Future<void> load() => _run(() async {
    await downloads.restore();
    final selected = lesson;
    return selected == null
        ? <OfflineOption>[]
        : await downloads.options(selected);
  });

  Future<void> _run(Future<List<OfflineOption>> Function() action) async {
    if (_command || isClosed || _closing || !downloads.available) return;
    _command = true;
    _problem = null;
    _emit();
    try {
      final options = await action();
      _options = downloads.available ? options : const [];
    } on OfflineFailure catch (failure) {
      _problem = failure.problem;
    } catch (_) {
      _problem = OfflineProblem.unavailable;
    } finally {
      _command = false;
      await refreshTrustedTime();
      _emit();
    }
  }

  Future<void> enqueue(String rendition) => _run(() async {
    final selected = lesson;
    if (selected == null ||
        !_options.any((option) => option.id == rendition)) {
      throw const OfflineFailure(OfflineProblem.denied);
    }
    await downloads.enqueue(selected, rendition);
    return _options;
  });

  void pause(OfflineBinding binding) => downloads.pause(binding);

  Future<void> resume(OfflineBinding binding) => _run(() async {
    await downloads.resume(binding);
    return _options;
  });

  Future<void> renew(OfflineBinding binding) => _run(() async {
    await downloads.renew(binding);
    return _options;
  });

  Future<void> remove(OfflineBinding binding) => _run(() async {
    await downloads.remove(binding);
    return _options;
  });

  @override
  Future<void> close() async {
    _closing = true;
    _clockTimer.cancel();
    await _subscription.cancel();
    await super.close();
  }
}
