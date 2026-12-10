import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../library/domain/library.dart';
import '../../library/domain/library_validation.dart';
import '../data/page_image.dart';
import '../domain/document.dart';

enum ReaderStage { loading, ready, blocked }

final class ReaderState {
  const ReaderState(
    this.stage, {
    this.info,
    this.page = 1,
    this.image,
    this.words = const [],
    this.marks = const [],
    this.problem,
    this.saving = false,
    this.saveFailed = false,
  });
  final ReaderStage stage;
  final DocumentInfo? info;
  final int page;
  final ui.Image? image;
  final List<PageWord> words;
  final List<ReaderMark> marks;
  final DocumentProblem? problem;
  final bool saving;
  final bool saveFailed;
}

final class ReaderBloc extends Cubit<ReaderState> {
  ReaderBloc(this._library, this._access, this._lesson)
    : super(const ReaderState(ReaderStage.loading));

  final LibrarySource _library;
  final DocumentAccess _access;
  final LessonRef _lesson;
  AuthorizedDocument? _source;
  DocumentInfo? _info;
  ui.Image? _image;
  List<ReaderMark> _marks = const [];
  List<PageWord> _words = const [];
  int _page = 1;
  int _revision = 0;
  int _searchRevision = 0;
  int _renderRevision = 0;
  bool _terminal = false;
  bool _started = false;
  bool _saving = false;
  bool _renewing = false;
  Timer? _timer;
  StreamSubscription<DocumentProblem>? _invalidations;
  Future<void>? _release;
  Future<void> _writes = Future<void>.value();
  Future<void> _loads = Future<void>.value();
  Future<void> _previews = Future<void>.value();

  bool get _valid =>
      !_terminal &&
      _source != null &&
      DateTime.now().isBefore(_source!.expiresAt);

  Future<void> start() async {
    if (_terminal || _started) return;
    _started = true;
    try {
      final detail = LibraryValidation.lessonDetail(
        _lesson,
        await _library.readLesson(_lesson),
      );
      if (_terminal) return;
      if (detail.access != LibraryAccess.allowed ||
          detail.lesson?.kind != LessonKind.document) {
        throw DocumentFailure(
          detail.access == LibraryAccess.expired
              ? DocumentProblem.expired
              : DocumentProblem.denied,
        );
      }
      final source = await _access.authorize(_lesson);
      if (_terminal) {
        await source.close();
        return;
      }
      _source = source;
      _info = source.info;
      if (_info!.lesson != _lesson ||
          (_info!.pdfBinding != null && source is! NativePageRenderer) ||
          !_valid) {
        throw const DocumentFailure(DocumentProblem.denied);
      }
      _invalidations = source.invalidations.listen(
        (problem) => unawaited(block(problem)),
        onError: (Object _) => unawaited(block(DocumentProblem.unavailable)),
        onDone: () => unawaited(block(DocumentProblem.unavailable)),
      );
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => unawaited(_tick()),
      );
      final snapshot = await source.readSnapshot().timeout(
        const Duration(seconds: 15),
      );
      if (!_valid) return;
      if (snapshot.marks.length > 2000 ||
          snapshot.marks.map((mark) => mark.id).toSet().length !=
              snapshot.marks.length ||
          snapshot.marks.any((mark) => mark.page > _info!.pages.length)) {
        throw const DocumentFailure(DocumentProblem.corrupt);
      }
      _marks = snapshot.marks;
      await goTo(snapshot.page.clamp(1, _info!.pages.length).toInt());
    } on DocumentFailure catch (failure) {
      await block(failure.problem);
    } on LibraryFailure catch (failure) {
      await block(switch (failure.kind) {
        LibraryError.denied => DocumentProblem.denied,
        LibraryError.expired => DocumentProblem.expired,
        _ => DocumentProblem.unavailable,
      });
    } catch (_) {
      await block(DocumentProblem.unavailable);
    }
  }

  void _emit({bool saveFailed = false}) {
    if (!_valid || isClosed) return;
    emit(
      ReaderState(
        _image == null ? ReaderStage.loading : ReaderStage.ready,
        info: _info,
        page: _page,
        image: _image,
        words: _words,
        marks: _marks,
        saving: _saving,
        saveFailed: saveFailed,
      ),
    );
  }

  Future<void> goTo(int page) async {
    if (!_valid ||
        _saving ||
        page < 1 ||
        page > _info!.pages.length ||
        (page == _page && _image != null)) {
      return;
    }
    final revision = ++_revision;
    ++_renderRevision;
    _page = page;
    final old = _image;
    _image = null;
    _words = const [];
    _emit();
    old?.dispose();
    final operation = _loads.then((_) => _load(page, revision));
    _loads = operation.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    await operation;
  }

  Future<void> _load(int page, int revision) async {
    if (!_valid || revision != _revision) return;
    ui.Image? decoded;
    try {
      final source = _source!;
      final words = await source
          .readWords(page)
          .timeout(const Duration(seconds: 15));
      if (!_valid || revision != _revision) return;
      if (words.length > 12000 ||
          words.fold<int>(0, (total, word) => total + word.text.length) >
              160000) {
        throw const DocumentFailure(DocumentProblem.corrupt);
      }
      decoded = await readDocumentImage(source, _info!.pages[page - 1]);
      if (!_valid || revision != _revision) return;
      _image = decoded;
      decoded = null;
      _words = List.unmodifiable(words);
      _emit();
      // Serialize position writes so stale page requests cannot overwrite
      // newer positions on the same authorized document.
      final write = _writes.then((_) async {
        if (_valid && revision == _revision) {
          await source.savePage(page).timeout(const Duration(seconds: 10));
        }
      });
      _writes = write.then<void>((_) {}, onError: (Object _, StackTrace _) {});
      try {
        await write;
      } catch (_) {
        if (revision == _revision) _emit(saveFailed: true);
      }
    } on DocumentFailure catch (failure) {
      if (revision == _revision) await block(failure.problem);
    } catch (_) {
      if (revision == _revision) await block(DocumentProblem.unavailable);
    } finally {
      decoded?.dispose();
    }
  }

  /// Keep page-space annotations and the current transform unchanged while
  /// replacing only the rendered pixels of the same authorized native page.
  Future<void> sharpen(int width) async {
    if (!_valid || _image == null || _info!.pdfBinding == null) return;
    final desired = width.clamp(1, 4096).toInt();
    if (desired <= _image!.width) return;
    final revision = _revision;
    final renderRevision = ++_renderRevision;
    final page = _page;
    final operation = _loads.then((_) async {
      if (!_valid ||
          revision != _revision ||
          renderRevision != _renderRevision) {
        return;
      }
      ui.Image? decoded;
      try {
        decoded = await readDocumentImage(
          _source!,
          _info!.pages[page - 1],
          renderWidth: desired,
        );
        if (!_valid ||
            revision != _revision ||
            renderRevision != _renderRevision) {
          return;
        }
        final old = _image;
        _image = decoded;
        decoded = null;
        _emit();
        old?.dispose();
      } on DocumentFailure catch (failure) {
        if (revision == _revision) await block(failure.problem);
      } catch (_) {
        if (revision == _revision) await block(DocumentProblem.unavailable);
      } finally {
        decoded?.dispose();
      }
    });
    _loads = operation.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    await operation;
  }

  Future<void> _tick() async {
    if (_terminal) return;
    if (!_valid) {
      await block(DocumentProblem.expired);
      return;
    }
    final source = _source!;
    final previous = source.expiresAt;
    if (_renewing ||
        previous.difference(DateTime.now()) > const Duration(seconds: 60)) {
      return;
    }
    _renewing = true;
    try {
      await source.renew().timeout(const Duration(seconds: 15));
      if (!_terminal &&
          (!_valid ||
              !source.expiresAt.isAfter(previous) ||
              source.info.lesson != _lesson ||
              source.info.revision != _info!.revision ||
              source.info.pdfBinding != _info!.pdfBinding ||
              source.info.watermark != _info!.watermark)) {
        await block(DocumentProblem.expired);
      }
    } catch (_) {
      await block(DocumentProblem.unavailable);
    } finally {
      _renewing = false;
    }
  }

  String _id() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Future<void> mark(
    MarkKind kind, {
    MarkColor color = MarkColor.yellow,
    int? first,
    int? last,
    String note = '',
    List<ReaderPoint> points = const [],
  }) async {
    if (!_valid || _image == null || _saving || _marks.length >= 2000) return;
    final page = _page;
    final begin = first == null || last == null ? null : min(first, last);
    final end = first == null || last == null ? null : max(first, last);
    if (begin != null &&
        (begin < 0 || end! >= _words.length || end - begin >= 500)) {
      return;
    }
    if (kind == MarkKind.note && note.trim().isEmpty) return;
    if (kind == MarkKind.ink && points.length < 2) return;
    final mark = ReaderMark(
      id: _id(),
      page: page,
      kind: kind,
      color: color,
      firstWord: begin,
      lastWord: end,
      note: note,
      boxes: begin == null
          ? const []
          : _words.sublist(begin, end! + 1).map((word) => word.box),
      points: points,
    );
    await _mutate(
      () => _source!.putMark(mark),
      () => _marks = List.unmodifiable([..._marks, mark]),
    );
  }

  void cancelSearch() {
    ++_searchRevision;
  }

  String _normalized(String value) => value
      .toLowerCase()
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll('‌', '');

  Future<ReaderSearchResult> search(String query) async {
    final needle = _normalized(query.trim());
    if (!_valid || needle.isEmpty || needle.length > 100) {
      return ReaderSearchResult(const [], complete: false);
    }
    final revision = ++_searchRevision;
    final hits = <ReaderHit>[];
    final clock = Stopwatch()..start();
    final count = _info!.pages.length;
    final source = _source!;
    for (var page = 1; page <= count; page++) {
      if (!_valid ||
          revision != _searchRevision ||
          clock.elapsed > const Duration(seconds: 30)) {
        return ReaderSearchResult(hits, complete: false);
      }
      final List<PageWord> words;
      try {
        words = page == _page && _image != null
            ? _words
            : await source.readWords(page).timeout(const Duration(seconds: 5));
        if (!_valid || revision != _searchRevision) {
          return ReaderSearchResult(const [], complete: false);
        }
        if (words.length > 12000 ||
            words.fold<int>(0, (total, word) => total + word.text.length) >
                160000) {
          throw const DocumentFailure(DocumentProblem.corrupt);
        }
      } on DocumentFailure catch (failure) {
        await block(failure.problem);
        return ReaderSearchResult(const [], complete: false);
      } catch (_) {
        return ReaderSearchResult(hits, complete: false);
      }
      for (var first = 0; first < words.length; first++) {
        var text = '';
        for (
          var last = first;
          last < words.length && last < first + 12;
          last++
        ) {
          text = last == first ? words[last].text : '$text ${words[last].text}';
          if (_normalized(text).contains(needle)) {
            hits.add(ReaderHit(page, first, last, text));
            break;
          }
          if (text.length >= needle.length + 256) break;
        }
        if (hits.length >= 100) {
          return ReaderSearchResult(hits, complete: false);
        }
      }
    }
    return ReaderSearchResult(hits, complete: true);
  }

  /// Render the active viewport on the existing serialized native queue.
  /// The caller owns the image; discard any obsolete or unauthorized result.
  Future<ui.Image?> renderDetail(
    int page,
    NativeRenderRegion region,
    bool Function() active,
  ) {
    final source = _source;
    if (!_valid ||
        _info?.pdfBinding == null ||
        source is! NativeRegionRenderer ||
        page != _page) {
      return Future<ui.Image?>.value();
    }
    final revision = _revision;
    final operation = _loads.then<ui.Image?>((_) async {
      if (!_valid || revision != _revision || !active()) return null;
      ui.Image? image;
      try {
        image = await (source as NativeRegionRenderer).renderRegion(
          page,
          region,
        );
        if (!_valid || revision != _revision || !active()) {
          image.dispose();
          return null;
        }
        return image;
      } on DocumentFailure catch (failure) {
        image?.dispose();
        await block(failure.problem);
        return null;
      } catch (_) {
        image?.dispose();
        await block(DocumentProblem.unavailable);
        return null;
      }
    });
    _loads = operation.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return operation;
  }

  /// Only visible page-list tiles request previews. A single queue avoids
  /// parallel full-size page downloads; disposed tiles are skipped.
  Future<ui.Image?> preview(int page, bool Function() active) =>
      _preview(page, active, 112);

  /// One native facing page shares the existing serialized preview queue.
  /// It never changes the active page or saved reading position.
  Future<ui.Image?> facingPage(int page, bool Function() active) {
    final info = _info;
    if (info == null ||
        info.pdfBinding == null ||
        facingPageNumber(_page, info.pages.length) != page) {
      return Future<ui.Image?>.value();
    }
    final revision = _revision;
    return _preview(page, () => revision == _revision && active(), 1200);
  }

  Future<ui.Image?> _preview(int page, bool Function() active, int width) {
    final operation = _previews.then<ui.Image?>((_) async {
      if (!_valid || !active() || page < 1 || page > _info!.pages.length) {
        return null;
      }
      if (_page == page && _image != null) return _image!.clone();
      ui.Image? image;
      try {
        image = await readDocumentImage(
          _source!,
          _info!.pages[page - 1],
          thumbnailWidth: width,
        );
        if (!_valid || !active()) {
          image.dispose();
          return null;
        }
        return image;
      } on DocumentFailure catch (failure) {
        image?.dispose();
        if (failure.problem == DocumentProblem.corrupt ||
            failure.problem == DocumentProblem.denied ||
            failure.problem == DocumentProblem.expired) {
          await block(failure.problem);
        }
        return null;
      } catch (_) {
        image?.dispose();
        return null;
      }
    });
    _previews = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }

  Future<void> editNote(String id, String note) async {
    if (note.trim().isEmpty || note.runes.length > 2000) return;
    final existing = _marks.where(
      (mark) => mark.id == id && mark.kind == MarkKind.note,
    );
    if (existing.isEmpty) return;
    final old = existing.single;
    final updated = ReaderMark(
      id: old.id,
      page: old.page,
      kind: old.kind,
      color: old.color,
      firstWord: old.firstWord,
      lastWord: old.lastWord,
      boxes: old.boxes,
      note: note.trim(),
    );
    await _mutate(
      () => _source!.putMark(updated),
      () => _marks = List.unmodifiable(
        _marks.map((mark) => mark.id == id ? updated : mark),
      ),
    );
  }

  Future<void> remove(String id) async {
    if (!_marks.any((mark) => mark.id == id)) return;
    await _mutate(
      () => _source!.deleteMark(id),
      () => _marks = List.unmodifiable(_marks.where((mark) => mark.id != id)),
    );
  }

  Future<void> _mutate(
    Future<void> Function() write,
    void Function() commit,
  ) async {
    if (!_valid || _saving || _image == null) return;
    _saving = true;
    _emit();
    var failed = false;
    try {
      await _writes;
      if (!_valid) return;
      await write().timeout(const Duration(seconds: 15));
      if (_valid) commit();
    } on DocumentFailure catch (failure) {
      if (failure.problem == DocumentProblem.denied ||
          failure.problem == DocumentProblem.expired) {
        await block(failure.problem);
      } else {
        failed = true;
      }
    } catch (_) {
      failed = true;
    } finally {
      _saving = false;
      _emit(saveFailed: failed);
    }
  }

  Future<void> block(DocumentProblem problem) {
    if (!_terminal) {
      _terminal = true;
      ++_revision;
      ++_searchRevision;
      ++_renderRevision;
      if (!isClosed) emit(ReaderState(ReaderStage.blocked, problem: problem));
      _image?.dispose();
      _image = null;
      _words = const [];
      _marks = const [];
      _info = null;
    }
    return _release ??= _disposeSource();
  }

  Future<void> _disposeSource() async {
    _timer?.cancel();
    final subscription = _invalidations;
    final source = _source;
    _invalidations = null;
    _source = null;
    // Initiate both releases immediately. Closing the authorized source
    // must not depend on the stream subscription's asynchronous cleanup.
    try {
      await Future.wait<void>([
        if (subscription != null) Future<void>.sync(subscription.cancel),
        if (source != null) Future<void>.sync(source.close),
      ]);
    } catch (_) {
      // The visible state is already blocked.
    }
  }

  @override
  Future<void> close() async {
    await block(DocumentProblem.unavailable);
    await super.close();
  }
}
