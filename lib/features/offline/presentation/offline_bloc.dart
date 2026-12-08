import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../library/domain/library.dart';
import '../data/offline_downloads.dart';
import '../domain/offline.dart';

final class OfflineViewState {
  const OfflineViewState({
    this.downloads = const [],
    this.options = const [],
    this.used = 0,
    this.busy = true,
    this.problem,
  });

  final List<DownloadState> downloads;
  final List<OfflineOption> options;
  final int used;
  final bool busy;
  final OfflineProblem? problem;
}

/// Page-scoped view state; the serialized queue survives navigation.
final class OfflineBloc extends Cubit<OfflineViewState> {
  OfflineBloc(this.downloads, this.lesson) : super(const OfflineViewState()) {
    _subscription = downloads.changes.listen((values) {
      if (!isClosed) {
        emit(
          OfflineViewState(
            downloads: values,
            options: state.options,
            used: values.fold<int>(0, (total, entry) => total + entry.received),
            busy: state.busy,
            problem: state.problem,
          ),
        );
      }
    });
  }

  final OfflineDownloads downloads;
  final LessonRef? lesson;
  late final StreamSubscription<List<DownloadState>> _subscription;
  bool _command = false;

  Future<void> load() => _run(() async {
    await downloads.restore();
    final selected = lesson;
    return selected == null
        ? <OfflineOption>[]
        : await downloads.options(selected);
  });

  Future<void> _run(Future<List<OfflineOption>> Function() action) async {
    if (_command || isClosed) return;
    _command = true;
    emit(
      OfflineViewState(
        downloads: downloads.states,
        options: state.options,
        used: state.used,
      ),
    );
    var options = state.options;
    OfflineProblem? problem;
    var used = state.used;
    try {
      options = await action();
      used = await downloads.store.usage();
    } on OfflineFailure catch (failure) {
      problem = failure.problem;
    } catch (_) {
      problem = OfflineProblem.unavailable;
    } finally {
      _command = false;
      if (!isClosed) {
        emit(
          OfflineViewState(
            downloads: downloads.states,
            options: options,
            used: used,
            busy: false,
            problem: problem,
          ),
        );
      }
    }
  }

  Future<void> enqueue(String rendition) => _run(() async {
    final selected = lesson;
    if (selected == null ||
        !state.options.any((option) => option.id == rendition)) {
      throw const OfflineFailure(OfflineProblem.denied);
    }
    await downloads.enqueue(selected, rendition);
    return state.options;
  });

  void pause(OfflineBinding binding) => downloads.pause(binding);

  Future<void> resume(OfflineBinding binding) => _run(() async {
    await downloads.resume(binding);
    return state.options;
  });

  Future<void> renew(OfflineBinding binding) => _run(() async {
    await downloads.renew(binding);
    return state.options;
  });

  Future<void> remove(OfflineBinding binding) => _run(() async {
    await downloads.remove(binding);
    return state.options;
  });

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
