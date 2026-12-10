import '../../library/domain/library.dart';

enum DocumentProblem { denied, expired, corrupt, unavailable }

final class DocumentFailure implements Exception {
  const DocumentFailure(this.problem);
  final DocumentProblem problem;
}

/// Normalized page-space geometry, independent of pixel density and zoom.
/// Coordinates use the top-left origin of the rendered immutable page.
final class PageBox {
  PageBox(this.left, this.top, this.right, this.bottom) {
    if (![
          left,
          top,
          right,
          bottom,
        ].every((v) => v.isFinite && v >= 0 && v <= 1) ||
        right <= left ||
        bottom <= top) {
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
  }

  final double left;
  final double top;
  final double right;
  final double bottom;

  bool contains(double x, double y) =>
      x >= left && x <= right && y >= top && y <= bottom;
}

final class PageWord {
  PageWord({required this.text, required this.box}) {
    if (text.trim().isEmpty || text.length > 256) {
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
  }
  final String text;
  final PageBox box;
}

final class DocumentPageRef {
  DocumentPageRef({
    required this.number,
    required this.width,
    required this.height,
    required int bytes,
    required String digest,
  }) : bytes = bytes,
       digest = digest {
    if (number < 1 ||
        width < 1 ||
        height < 1 ||
        width * height > 20000000 ||
        bytes < 24 ||
        bytes > 32 * 1024 * 1024 ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(digest)) {
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
  }

  /// Geometry from the admitted native PDF. No synthetic PNG length/hash.
  DocumentPageRef.native({
    required this.number,
    required this.width,
    required this.height,
  }) : bytes = null,
       digest = null {
    if (number < 1 ||
        width < 1 ||
        height < 1 ||
        width > 20000 ||
        height > 20000 ||
        width * height > 20000000) {
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
  }

  final int number;
  final int width;
  final int height;
  final int? bytes;
  final String? digest;
  bool get native => bytes == null;
}

final class DocumentChapter {
  const DocumentChapter(this.title, this.page);
  final String title;
  final int page;
}

final class DocumentInfo {
  DocumentInfo({
    required this.lesson,
    required this.revision,
    required this.watermark,
    required Iterable<DocumentPageRef> pages,
    Iterable<DocumentChapter> chapters = const [],
    this.pdfBinding,
  }) : pages = List.unmodifiable(pages),
       chapters = List.unmodifiable(chapters) {
    if (revision.trim().isEmpty ||
        revision.length > 200 ||
        watermark.trim().isEmpty ||
        watermark.runes.length > 100 ||
        watermark.runes.any((rune) => rune < 32 || rune == 127) ||
        this.pages.isEmpty ||
        this.pages.length > 300 ||
        this.chapters.length > 300) {
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
    final binding = pdfBinding;
    if ((binding != null &&
            (binding.lesson != lesson ||
                binding.revision != revision ||
                !validPdfBinding(binding))) ||
        this.pages.any((page) => page.native != (binding != null))) {
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
    for (var index = 0; index < this.pages.length; index++) {
      if (this.pages[index].number != index + 1) {
        throw const DocumentFailure(DocumentProblem.corrupt);
      }
    }
    if (this.chapters.any(
      (chapter) =>
          chapter.title.trim().isEmpty ||
          chapter.title.length > 300 ||
          chapter.page < 1 ||
          chapter.page > this.pages.length,
    )) {
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
  }

  final LessonRef lesson;
  final String revision;
  final String watermark;
  final List<DocumentPageRef> pages;
  final List<DocumentChapter> chapters;
  final PdfBinding? pdfBinding;
}

/// The native generation must not inherit raster text anchors silently.
/// A canonical SDK adapter must authenticate this full identity.
typedef PdfBinding = ({
  String account,
  String device,
  LessonRef lesson,
  String asset,
  String generation,
  String revision,
});

bool validPdfBinding(PdfBinding binding) =>
    [
      binding.account,
      binding.device,
      binding.lesson.course.courseId,
      binding.lesson.course.versionId,
      binding.lesson.lessonId,
      binding.asset,
      binding.generation,
      binding.revision,
    ].every(
      (id) =>
          id.isNotEmpty &&
          id.length <= 200 &&
          id.trim() == id &&
          !id.runes.any((rune) => rune < 32 || rune == 127),
    );

enum MarkKind { highlight, underline, note, bookmark, ink }

enum MarkColor { yellow, green, rose, blue, orange }

final class ReaderPoint {
  ReaderPoint(this.x, this.y) {
    if (!x.isFinite || !y.isFinite || x < 0 || x > 1 || y < 0 || y > 1) {
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
  }
  final double x;
  final double y;
}

/// Annotations never modify the original document. Text excerpts are not
/// stored: the authorized page text layer supplies them when needed.
final class ReaderMark {
  ReaderMark({
    required this.id,
    required this.page,
    required this.kind,
    this.color = MarkColor.yellow,
    this.firstWord,
    this.lastWord,
    this.note = '',
    Iterable<PageBox> boxes = const [],
    Iterable<ReaderPoint> points = const [],
  }) : boxes = List.unmodifiable(boxes),
       points = List.unmodifiable(points) {
    if (!RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(id) ||
        page < 1 ||
        note.runes.length > 2000 ||
        this.boxes.length > 500 ||
        this.points.length > 2000 ||
        ((firstWord == null) != (lastWord == null)) ||
        (firstWord != null &&
            (firstWord! < 0 ||
                lastWord! < firstWord! ||
                lastWord! - firstWord! >= 500)) ||
        ((kind == MarkKind.highlight || kind == MarkKind.underline) &&
            (firstWord == null || this.boxes.isEmpty)) ||
        (kind == MarkKind.ink && this.points.length < 2) ||
        (kind != MarkKind.ink && this.points.isNotEmpty) ||
        (kind == MarkKind.bookmark &&
            (firstWord != null || this.boxes.isNotEmpty)) ||
        (kind == MarkKind.note && note.trim().isEmpty)) {
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
  }

  final String id;
  final int page;
  final MarkKind kind;
  final MarkColor color;
  final int? firstWord;
  final int? lastWord;
  final String note;
  final List<PageBox> boxes;
  final List<ReaderPoint> points;
}

final class ReaderSnapshot {
  ReaderSnapshot({required this.page, required Iterable<ReaderMark> marks})
    : marks = List.unmodifiable(marks);
  final int page;
  final List<ReaderMark> marks;
}

/// Application port, not a wire schema. The approved adapter owns exact
/// account/device/lesson/revision binding, authenticated reads and renewal.
/// Notes and position are scoped by that binding; no unrestricted PDF URL.
/// A raster-only source returns an empty word list, never invented OCR.
abstract interface class DocumentAccess {
  Future<AuthorizedDocument> authorize(LessonRef lesson);
}

abstract interface class AuthorizedDocument {
  DocumentInfo get info;
  DateTime get expiresAt;
  Stream<DocumentProblem> get invalidations;
  Stream<List<int>> readPage(int number);
  Future<List<PageWord>> readWords(int number);
  Future<ReaderSnapshot> readSnapshot();
  Future<void> putMark(ReaderMark mark);
  Future<void> deleteMark(String id);
  Future<void> savePage(int number);
  Future<void> renew();
  Future<void> close();
}

final class ReaderHit {
  const ReaderHit(this.page, this.first, this.last, this.preview);
  final int page;
  final int first;
  final int last;
  final String preview;
}

final class ReaderSearchResult {
  ReaderSearchResult(Iterable<ReaderHit> hits, {required this.complete})
    : hits = List.unmodifiable(hits);
  final List<ReaderHit> hits;
  final bool complete;
}

/// Pair pages in reading order without creating a synthetic trailing page.
int? facingPageNumber(int page, int count) {
  if (page < 1 || page > count) return null;
  final facing = page.isOdd ? page + 1 : page - 1;
  return facing <= count ? facing : null;
}
