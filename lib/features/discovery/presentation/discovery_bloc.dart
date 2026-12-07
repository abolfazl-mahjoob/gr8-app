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
          entries: List.unmodifiable(merged.values),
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
              (item.durationMinutes ?? 0) < 0 ||
              (item.lessonCount ?? 0) < 0,
        )) {
      throw const DiscoveryFailure(DiscoveryError.invalidResponse);
    }
    return List.unmodifiable(
      {for (final item in result.entries) item.id: item}.values,
    );
  }

  void _pageFailed(DiscoveryState previous, DiscoveryError error) => emit(
    DiscoveryState(
      previous.query,
      DiscoveryStage.ready,
      entries: previous.entries,
      nextCursor: previous.nextCursor,
      pageError: error,
    ),
  );
}
