import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/library.dart';
import '../domain/library_validation.dart';

enum LibraryStage { loading, ready, failed }

final class LibraryLoadState<T> {
  const LibraryLoadState(this.stage, {this.value, this.error});
  final LibraryStage stage;
  final T? value;
  final LibraryError? error;
}

/// Every refresh clears the prior snapshot, including previously allowed
/// details. Requests are fenced by route lifetime and request generation.
final class LibraryLoadBloc<T> extends Cubit<LibraryLoadState<T>> {
  LibraryLoadBloc(this._read)
    : super(LibraryLoadState<T>(LibraryStage.loading));

  final Future<T> Function() _read;
  int _revision = 0;

  Future<void> load() async {
    if (isClosed) return;
    final revision = ++_revision;
    emit(LibraryLoadState<T>(LibraryStage.loading));
    try {
      final result = await _read();
      if (!isClosed && revision == _revision) {
        emit(LibraryLoadState<T>(LibraryStage.ready, value: result));
      }
    } on LibraryFailure catch (failure) {
      if (!isClosed && revision == _revision) {
        emit(LibraryLoadState<T>(LibraryStage.failed, error: failure.kind));
      }
    } catch (_) {
      if (!isClosed && revision == _revision) {
        emit(
          LibraryLoadState<T>(
            LibraryStage.failed,
            error: LibraryError.unavailable,
          ),
        );
      }
    }
  }
}

final class LibraryListState {
  const LibraryListState(
    this.query,
    this.stage, {
    this.courses = const [],
    this.nextCursor,
    this.loadingMore = false,
    this.error,
    this.pageError,
  });

  final LibraryQuery query;
  final LibraryStage stage;
  final List<LibraryCourse> courses;
  final String? nextCursor;
  final bool loadingMore;
  final LibraryError? error;
  final LibraryError? pageError;
}

final class LibraryListBloc extends Cubit<LibraryListState> {
  LibraryListBloc(this._source)
    : super(const LibraryListState(LibraryQuery(), LibraryStage.loading));

  final LibrarySource _source;
  int _revision = 0;
  final Set<String> _consumed = {};

  bool _current(int revision) => !isClosed && revision == _revision;

  Future<void> load(LibraryQuery query) async {
    if (isClosed) return;
    final revision = ++_revision;
    _consumed.clear();
    emit(LibraryListState(query, LibraryStage.loading));
    try {
      if (query.term.runes.length > 100) LibraryValidation.invalid();
      final value = LibraryValidation.page(await _source.readLibrary(query));
      if (!_current(revision)) return;
      emit(
        LibraryListState(
          query,
          LibraryStage.ready,
          courses: value.courses,
          nextCursor: value.nextCursor,
        ),
      );
    } on LibraryFailure catch (failure) {
      if (_current(revision)) {
        emit(LibraryListState(query, LibraryStage.failed, error: failure.kind));
      }
    } catch (_) {
      if (_current(revision)) {
        emit(
          LibraryListState(
            query,
            LibraryStage.failed,
            error: LibraryError.unavailable,
          ),
        );
      }
    }
  }

  Future<void> next() async {
    if (isClosed ||
        state.stage != LibraryStage.ready ||
        state.loadingMore ||
        state.nextCursor == null) {
      return;
    }
    final previous = state;
    final revision = _revision;
    final cursor = previous.nextCursor!;
    emit(
      LibraryListState(
        previous.query,
        LibraryStage.ready,
        courses: previous.courses,
        nextCursor: cursor,
        loadingMore: true,
      ),
    );
    try {
      final value = LibraryValidation.page(
        await _source.readLibrary(previous.query, cursor: cursor),
      );
      if (!_current(revision)) return;
      if (value.nextCursor == cursor || _consumed.contains(value.nextCursor)) {
        LibraryValidation.invalid();
      }
      _consumed.add(cursor);
      final merged = {
        for (final course in previous.courses) course.ref: course,
        for (final course in value.courses) course.ref: course,
      };
      emit(
        LibraryListState(
          previous.query,
          LibraryStage.ready,
          courses: List.unmodifiable(merged.values.take(500)),
          nextCursor: merged.length >= 500 || _consumed.length >= 50
              ? null
              : value.nextCursor,
        ),
      );
    } on LibraryFailure catch (failure) {
      if (_current(revision)) _failedPage(previous, failure.kind);
    } catch (_) {
      if (_current(revision)) _failedPage(previous, LibraryError.unavailable);
    }
  }

  void _failedPage(LibraryListState previous, LibraryError error) {
    // Definitive loss of access invalidates the previously retained library.
    if (error == LibraryError.denied || error == LibraryError.expired) {
      emit(LibraryListState(previous.query, LibraryStage.failed, error: error));
      return;
    }
    emit(
      LibraryListState(
        previous.query,
        LibraryStage.ready,
        courses: previous.courses,
        nextCursor: previous.nextCursor,
        pageError: error,
      ),
    );
  }
}
