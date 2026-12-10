import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/discovery.dart';

enum DiscoveryStage { prompt, loading, ready, failed }

final class DiscoveryState {
  const DiscoveryState(
    this.query,
    this.stage, {
    this.entries = const [],
    this.nextCursor,
    this.error,
    this.loadingMore = false,
    this.pageError,
  });

  final DiscoveryQuery query;
  final DiscoveryStage stage;
  final List<DiscoveryEntry> entries;
  final String? nextCursor;
  final DiscoveryError? error;
  final bool loadingMore;
  final DiscoveryError? pageError;
}

/// Route-owned state. A new search invalidates all older requests, including
/// pagination; disposing the route prevents results from leaking across users.
final class DiscoveryBloc extends Cubit<DiscoveryState> {
  DiscoveryBloc(this._source, DiscoveryQuery initial)
    : super(DiscoveryState(initial, DiscoveryStage.prompt));

  final DiscoverySource _source;
  int _revision = 0;
  final Set<String> _consumed = {};

  bool _current(int revision) => !isClosed && revision == _revision;

  Future<void> load(DiscoveryQuery query) async {
    if (isClosed) return;
    final revision = ++_revision;
    _consumed.clear();
    if (query.term.runes.length > 100 ||
        (query.mode == DiscoveryMode.related &&
            (query.anchor == null || query.anchor!.trim().isEmpty))) {
      emit(
        DiscoveryState(
          query,
          DiscoveryStage.failed,
          error: DiscoveryError.invalidResponse,
        ),
      );
      return;
    }
    if (query.requiresTerm && query.term.trim().isEmpty) {
      emit(DiscoveryState(query, DiscoveryStage.prompt));
      return;
    }
    emit(DiscoveryState(query, DiscoveryStage.loading));
    try {
      final result = await _source.read(query);
      if (!_current(revision)) return;
      final rows = _validate(query, result);
      emit(
        DiscoveryState(
          query,
          DiscoveryStage.ready,
          entries: rows,
          nextCursor: result.nextCursor,
        ),
      );
    } on DiscoveryFailure catch (failure) {
      if (_current(revision)) {
        emit(DiscoveryState(query, DiscoveryStage.failed, error: failure.kind));
      }
    } catch (_) {
      if (_current(revision)) {
        emit(
          DiscoveryState(
            query,
            DiscoveryStage.failed,
            error: DiscoveryError.unavailable,
          ),
        );
      }
    }
  }

  Future<void> next() async {
    if (isClosed ||
        state.stage != DiscoveryStage.ready ||
        state.loadingMore ||
        state.nextCursor == null) {
      return;
    }
    final previous = state;
    final revision = _revision;
    final cursor = previous.nextCursor!;
    emit(
      DiscoveryState(
        previous.query,
        DiscoveryStage.ready,
        entries: previous.entries,
        nextCursor: cursor,
        loadingMore: true,
      ),
    );
    try {
      final result = await _source.read(previous.query, cursor: cursor);
      if (!_current(revision)) return;
      final rows = _validate(previous.query, result);
      if (result.nextCursor == cursor ||
          _consumed.contains(result.nextCursor)) {
        throw const DiscoveryFailure(DiscoveryError.invalidResponse);
      }
      _consumed.add(cursor);
      final merged = {
        for (final item in previous.entries) item.id: item,
        for (final item in rows) item.id: item,
      };
      emit(
        DiscoveryState(
          previous.query,
          DiscoveryStage.ready,
          entries: List.unmodifiable(merged.values.take(500)),
          // Bound retained catalog data on long-running native sessions.
          nextCursor: merged.length >= 500 || _consumed.length >= 50
              ? null
              : result.nextCursor,
        ),
      );
    } on DiscoveryFailure catch (failure) {
      if (_current(revision)) _pageFailed(previous, failure.kind);
    } catch (_) {
      if (_current(revision)) {
        _pageFailed(previous, DiscoveryError.unavailable);
      }
    }
  }

  List<DiscoveryEntry> _validate(
    DiscoveryQuery query,
    DiscoveryPageData result,
  ) {
    final cursor = result.nextCursor;
    if (result.entries.length > 50 ||
        (cursor != null &&
            (cursor.isEmpty ||
                cursor.length > 2048 ||
                result.entries.isEmpty)) ||
        result.entries.any(
          (item) =>
              item.id.trim().isEmpty ||
              item.kind != query.kind ||
              item.title.trim().isEmpty ||
              (item.reference != null && item.reference!.trim().isEmpty) ||
              (item.durationMinutes ?? 0) < 0 ||
              (item.lessonCount ?? 0) < 0 ||
              !_validPath(item),
        )) {
      throw const DiscoveryFailure(DiscoveryError.invalidResponse);
    }
    return List.unmodifiable(
      {for (final item in result.entries) item.id: item}.values,
    );
  }

  bool _validPath(DiscoveryEntry entry) {
    final path = entry.path;
    if (path == null) return true;
    if (entry.kind != DiscoveryKind.path || path.stages.length > 200) {
      return false;
    }
    bool percent(int? value) => value == null || (value >= 0 && value <= 100);
    bool id(String value) =>
        value.isNotEmpty && value.length <= 160 && value.trim() == value;
    final ids = <String>{};
    final count = path.completedStages;
    return percent(path.progressPercent) &&
        (count == null || (count >= 0 && count <= path.stages.length)) &&
        path.stages.every(
          (stage) =>
              id(stage.id) &&
              ids.add(stage.id) &&
              id(stage.courseId) &&
              (stage.courseReference == null || id(stage.courseReference!)) &&
              stage.title.trim().isNotEmpty &&
              stage.label.trim().isNotEmpty &&
              percent(stage.progressPercent) &&
              (stage.lessonCount ?? 0) >= 0,
        ) &&
        (path.nextStageId == null || ids.contains(path.nextStageId));
  }

  void _pageFailed(DiscoveryState previous, DiscoveryError error) {
    if (error == DiscoveryError.denied) {
      emit(DiscoveryState(previous.query, DiscoveryStage.failed, error: error));
      return;
    }
    emit(
      DiscoveryState(
        previous.query,
        DiscoveryStage.ready,
        entries: previous.entries,
        nextCursor: previous.nextCursor,
        pageError: error,
      ),
    );
  }
}

final class DiscoveryDetailState {
  const DiscoveryDetailState(this.stage, {this.detail, this.error});

  final DiscoveryStage stage;
  final DiscoveryCourseDetail? detail;
  final DiscoveryError? error;
}

/// A selected course is re-read from the catalog. Search metadata never
/// substitutes for a denied, unpublished or unavailable course detail.
final class DiscoveryDetailBloc extends Cubit<DiscoveryDetailState> {
  DiscoveryDetailBloc(this._source, this._selected)
    : super(const DiscoveryDetailState(DiscoveryStage.loading));

  final DiscoverySource _source;
  final DiscoveryEntry _selected;
  int _revision = 0;

  Future<void> load() async {
    if (isClosed) return;
    final revision = ++_revision;
    emit(const DiscoveryDetailState(DiscoveryStage.loading));
    try {
      final reference = _selected.reference;
      if (_selected.kind != DiscoveryKind.course || reference == null) {
        throw const DiscoveryFailure(DiscoveryError.invalidResponse);
      }
      final detail = await _source.readCourse(reference);
      if (isClosed || revision != _revision) return;
      if (detail.entry.kind != DiscoveryKind.course ||
          detail.entry.reference != reference ||
          detail.entry.id != _selected.id ||
          detail.entry.title.trim().isEmpty) {
        throw const DiscoveryFailure(DiscoveryError.invalidResponse);
      }
      emit(DiscoveryDetailState(DiscoveryStage.ready, detail: detail));
    } on DiscoveryFailure catch (failure) {
      if (!isClosed && revision == _revision) {
        emit(DiscoveryDetailState(DiscoveryStage.failed, error: failure.kind));
      }
    } catch (_) {
      if (!isClosed && revision == _revision) {
        emit(
          const DiscoveryDetailState(
            DiscoveryStage.failed,
            error: DiscoveryError.unavailable,
          ),
        );
      }
    }
  }
}
