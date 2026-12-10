import 'dart:async';
import 'dart:ui' as ui;

import 'package:pdfrx/pdfrx.dart';

import '../domain/document.dart';
import 'page_image.dart';
import 'pdf_byte_source.dart';

/// Candidate authority interface, not a wire schema. The approved SDK must
/// authenticate the exact binding and keep snapshots separate from raster
/// anchors. Only the probe fixture implements this port today.
abstract interface class NativePdfAuthority implements AuthorizedPdfBytes {
  String get watermark;
  Future<ReaderSnapshot> readSnapshot();
  Future<void> putMark(ReaderMark mark);
  Future<void> deleteMark(String id);
  Future<void> savePage(int number);
  Future<void> renew();
}

/// Native renderer for the existing ReaderBloc. The authorized SDK must
/// explicitly supply its authority; no production route activates it yet.
final class PdfiumDocument
    implements AuthorizedDocument, NativePageRenderer, NativeRegionRenderer {
  PdfiumDocument._(this._authority, this._reader, this._document, this.info);

  final NativePdfAuthority _authority;
  final BoundedPdfReader _reader;
  final PdfDocument _document;
  @override
  final DocumentInfo info;
  Future<void> _tail = Future<void>.value();
  Future<void>? _closing;
  bool _closed = false;

  static Future<PdfiumDocument> open(
    NativePdfAuthority authority,
    PdfBinding expected,
  ) async {
    BoundedPdfReader? reader;
    PdfDocument? document;
    try {
      reader = BoundedPdfReader(authority, expected);
      final active = reader;
      await pdfrxFlutterInitialize();
      document = await PdfDocument.openCustom(
        read: active.read,
        fileSize: active.length,
        sourceName: 'gr8-protected-pdf',
        maxSizeToCacheOnMemory: 0,
        useProgressiveLoading: false,
      );
      active.ensureOpen();
      if (document.pages.isEmpty || document.pages.length > 300) {
        throw const DocumentFailure(DocumentProblem.corrupt);
      }
      final pages = <DocumentPageRef>[];
      for (final page in document.pages) {
        if (!page.width.isFinite ||
            !page.height.isFinite ||
            page.width <= 0 ||
            page.height <= 0) {
          throw const DocumentFailure(DocumentProblem.corrupt);
        }
        pages.add(
          DocumentPageRef.native(
            number: pages.length + 1,
            width: page.width.ceil(),
            height: page.height.ceil(),
          ),
        );
      }
      final outline = await document.loadOutline();
      active.ensureOpen();
      final chapters = _chapters(outline, pages.length);
      final info = DocumentInfo(
        lesson: expected.lesson,
        revision: expected.revision,
        watermark: authority.watermark,
        pages: pages,
        chapters: chapters,
        pdfBinding: expected,
      );
      active.ensureOpen();
      return PdfiumDocument._(authority, active, document, info);
    } catch (_) {
      try {
        await reader?.close();
        if (reader == null) await authority.close();
      } finally {
        await document?.dispose();
      }
      rethrow;
    }
  }

  /// Only local, in-range page destinations are admitted. Bound the Dart
  /// projection without following external links or executing PDF actions.
  static List<DocumentChapter> _chapters(
    List<PdfOutlineNode> nodes,
    int pageCount,
  ) {
    final chapters = <DocumentChapter>[];
    var visited = 0;
    void visit(List<PdfOutlineNode> items, int depth) {
      if (depth > 12) return;
      for (final node in items) {
        if (visited >= 1000 || chapters.length >= 300) return;
        visited++;
        final page = node.dest?.pageNumber;
        final title = node.title.trim().replaceAll(RegExp(r'\s+'), ' ');
        if (page != null &&
            page >= 1 &&
            page <= pageCount &&
            title.isNotEmpty &&
            title.length <= 300 &&
            !title.runes.any(
              (rune) =>
                  rune < 32 ||
                  rune == 127 ||
                  (rune >= 0x202a && rune <= 0x202e) ||
                  (rune >= 0x2066 && rune <= 0x2069),
            )) {
          chapters.add(DocumentChapter(title, page));
        }
        visit(node.children, depth + 1);
      }
    }

    visit(nodes, 0);
    return List.unmodifiable(chapters);
  }

  @override
  DateTime get expiresAt => _authority.expiresAt;
  @override
  Stream<DocumentProblem> get invalidations => _reader.invalidations;

  void _ensure() {
    if (_closed) throw const DocumentFailure(DocumentProblem.denied);
    _reader.ensureOpen();
    if (_authority.watermark != info.watermark) {
      _reader.invalidate(DocumentProblem.denied);
      throw const DocumentFailure(DocumentProblem.denied);
    }
  }

  Future<T> _run<T>(Future<T> Function() action) {
    final next = _tail.then((_) async {
      _ensure();
      return action();
    });
    _tail = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  PdfPage _page(int number) {
    if (number < 1 || number > info.pages.length) {
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
    return _document.pages[number - 1];
  }

  @override
  Future<ui.Image> renderPage(int number, int width, int height) =>
      _run(() async {
        if (width < 1 ||
            height < 1 ||
            width > 4096 ||
            width * height > 20000000) {
          throw const DocumentFailure(DocumentProblem.corrupt);
        }
        return _render(number, 0, 0, width, height, width, height);
      });

  @override
  Future<ui.Image> renderRegion(int number, NativeRenderRegion region) =>
      _run(
        () => _render(
          number,
          region.x,
          region.y,
          region.width,
          region.height,
          region.fullWidth,
          region.fullHeight,
        ),
      );

  Future<ui.Image> _render(
    int number,
    int x,
    int y,
    int width,
    int height,
    int fullWidth,
    int fullHeight,
  ) async {
    final rendered = await _page(number).render(
      x: x,
      y: y,
      width: width,
      height: height,
      fullWidth: fullWidth.toDouble(),
      fullHeight: fullHeight.toDouble(),
    );
    if (rendered == null) {
      throw const DocumentFailure(DocumentProblem.unavailable);
    }
    ui.Image? image;
    try {
      _ensure();
      image = await rendered.createImage();
      _ensure();
      if (image.width != width || image.height != height) {
        throw const DocumentFailure(DocumentProblem.corrupt);
      }
      final result = image;
      image = null;
      return result;
    } finally {
      image?.dispose();
      rendered.dispose();
    }
  }

  // Recover logical order only for unambiguous horizontal single-script
  // words. Preserve the engine order for mixed, marked or ambiguous tokens.
  static final _rtlLetters = RegExp(
    r'^[\u0621-\u063a\u0641-\u064a\u066e-\u066f\u0671-\u06d3]+$',
  );
  static final _ltrLettersAndDigits = RegExp(r'^[A-Za-z0-9]+$');

  static String _logicalWord(String word, List<ui.Rect> boxes) {
    final rtl = _rtlLetters.hasMatch(word);
    if ((!rtl && !_ltrLettersAndDigits.hasMatch(word)) ||
        word.length < 2 ||
        boxes.length != word.length ||
        boxes.any((box) => box.isEmpty)) {
      return word;
    }
    final indices = List<int>.generate(word.length, (index) => index)
      ..sort((a, b) => boxes[a].center.dx.compareTo(boxes[b].center.dx));
    final horizontal =
        boxes[indices.last].center.dx - boxes[indices.first].center.dx;
    var minY = boxes.first.center.dy;
    var maxY = minY;
    for (final box in boxes) {
      if (box.center.dy < minY) minY = box.center.dy;
      if (box.center.dy > maxY) maxY = box.center.dy;
    }
    if (horizontal <= maxY - minY) return word;
    for (var i = 1; i < indices.length; i++) {
      final before = boxes[indices[i - 1]];
      final after = boxes[indices[i]];
      if (after.center.dx - before.center.dx < 0.01) return word;
    }
    return String.fromCharCodes(
      (rtl ? indices.reversed : indices).map((index) => word.codeUnitAt(index)),
    );
  }

  @override
  Future<List<PageWord>> readWords(int number) => _run(() async {
    final page = _page(number);
    final raw = await page.loadText();
    _ensure();
    if (raw == null || raw.fullText.trim().isEmpty) return const <PageWord>[];
    if (raw.fullText.length > 160000 ||
        raw.charRects.length != raw.fullText.length) {
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
    final words = <PageWord>[];
    for (final match in RegExp(r'[^\s]+').allMatches(raw.fullText)) {
      final word = match.group(0)!;
      if (word.length > 256 || words.length >= 12000) {
        throw const DocumentFailure(DocumentProblem.corrupt);
      }
      ui.Rect? bounds;
      final boxes = <ui.Rect>[];
      for (var index = match.start; index < match.end; index++) {
        final box = raw.charRects[index].toRect(page: page);
        if (!box.left.isFinite ||
            !box.top.isFinite ||
            !box.right.isFinite ||
            !box.bottom.isFinite) {
          throw const DocumentFailure(DocumentProblem.corrupt);
        }
        boxes.add(box);
        if (!box.isEmpty) {
          bounds = bounds == null ? box : bounds.expandToInclude(box);
        }
      }
      if (bounds == null) continue;
      final left = (bounds.left / page.width).clamp(0.0, 1.0).toDouble();
      final right = (bounds.right / page.width).clamp(0.0, 1.0).toDouble();
      final top = (bounds.top / page.height).clamp(0.0, 1.0).toDouble();
      final bottom = (bounds.bottom / page.height).clamp(0.0, 1.0).toDouble();
      if (right <= left || bottom <= top) continue;
      words.add(
        PageWord(
          text: _logicalWord(word, boxes),
          box: PageBox(left, top, right, bottom),
        ),
      );
    }
    _ensure();
    return List<PageWord>.unmodifiable(words);
  });

  // No raw page bytes or raster fallback for a native session.
  @override
  Stream<List<int>> readPage(int number) =>
      Stream<List<int>>.error(const DocumentFailure(DocumentProblem.denied));

  @override
  Future<ReaderSnapshot> readSnapshot() => _run(() async {
    final snapshot = await _authority.readSnapshot();
    _ensure();
    return snapshot;
  });
  @override
  Future<void> putMark(ReaderMark mark) => _run(() async {
    _page(mark.page);
    await _authority.putMark(mark);
    _ensure();
  });
  @override
  Future<void> deleteMark(String id) => _run(() async {
    await _authority.deleteMark(id);
    _ensure();
  });
  @override
  Future<void> savePage(int number) => _run(() async {
    _page(number);
    await _authority.savePage(number);
    _ensure();
  });
  @override
  Future<void> renew() => _run(() async {
    await _authority.renew();
    _ensure();
  });

  @override
  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    _closed = true;
    // Invalidate byte reads first; native disposal must follow in-flight
    // PDFium work, never race a live handle.
    try {
      await _reader.close();
    } finally {
      await _tail;
      await _document.dispose();
    }
  }
}
