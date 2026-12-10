import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:gr8_app/features/documents/domain/document.dart';
import 'package:gr8_app/features/library/domain/library.dart';

const readerCourse = (courseId: 'reader-course', versionId: 'reader-version');
const readerLesson = (course: readerCourse, lessonId: 'reader-document');
const audioLesson = (course: readerCourse, lessonId: 'reader-audio');
const videoLesson = (course: readerCourse, lessonId: 'reader-video');
const lockedLesson = (course: readerCourse, lessonId: 'reader-locked');

const documentLesson = LibraryLesson(
  ref: readerLesson,
  title: 'اصول مدیریت محصول',
  kind: LessonKind.document,
  access: LibraryAccess.allowed,
);
const sampleAudio = LibraryLesson(
  ref: audioLesson,
  title: 'توضیحات تکمیلی',
  kind: LessonKind.audio,
  access: LibraryAccess.allowed,
  durationSeconds: 480,
);
const sampleVideo = LibraryLesson(
  ref: videoLesson,
  title: 'معرفی دوره',
  kind: LessonKind.video,
  access: LibraryAccess.allowed,
  durationSeconds: 720,
  completed: true,
);
const sampleLocked = LibraryLesson(
  ref: lockedLesson,
  title: 'آزمون فصل اول',
  kind: LessonKind.assessment,
  access: LibraryAccess.denied,
);

final class ReaderLibrary implements LibrarySource {
  bool denied = false;
  final reads = <LessonRef>[];

  @override
  Future<LibraryCourseDetail> readCourse(CourseRef ref) async =>
      LibraryCourseDetail(
        course: LibraryCourse(
          ref: readerCourse,
          title: 'دوره جامع مدیریت محصول',
          subtitle: 'از شناخت مسئله تا خلق ارزش',
          access: denied ? LibraryAccess.denied : LibraryAccess.allowed,
          progressPercent: 45,
        ),
        sections: denied
            ? []
            : [
                LibrarySection(
                  id: 'intro',
                  title: 'فصل اول — مقدمات',
                  lessons: const [
                    sampleVideo,
                    documentLesson,
                    sampleAudio,
                    sampleLocked,
                  ],
                ),
              ],
        resume: denied ? null : readerLesson,
      );

  @override
  Future<LibraryLessonDetail> readLesson(LessonRef ref) async {
    reads.add(ref);
    if (denied || ref == lockedLesson) {
      return LibraryLessonDetail(ref: ref, access: LibraryAccess.denied);
    }
    final lesson = [
      documentLesson,
      sampleAudio,
      sampleVideo,
    ].singleWhere((lesson) => lesson.ref == ref);
    return LibraryLessonDetail(
      ref: ref,
      access: LibraryAccess.allowed,
      lesson: lesson,
    );
  }

  @override
  Future<LibraryPageData> readLibrary(
    LibraryQuery query, {
    String? cursor,
  }) async =>
      LibraryPageData(courses: [(await readCourse(readerCourse)).course]);

  @override
  Future<List<LibrarySubscription>> readSubscriptions() async => [];
}

final class FixturePage {
  FixturePage(this.bytes, this.words);
  final Uint8List bytes;
  final List<PageWord> words;
  DocumentPageRef reference(int number) => DocumentPageRef(
    number: number,
    width: 720,
    height: 1000,
    bytes: bytes.length,
    digest: sha256.convert(bytes).toString(),
  );
}

Future<FixturePage> createReaderFixture() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 720, 1000),
    Paint()..color = const Color(0xFFFAF8F3),
  );
  final words = <PageWord>[];
  final lines = [
    'فصل اول',
    'اصول مدیریت محصول',
    'شناخت مسئله آغاز مسیر یادگیری است.',
    'پیش از طراحی باید نیاز کاربر را بشناسیم.',
    'ارزش محصول از حل مسئله واقعی ایجاد می‌شود.',
    'یادگیری مؤثر نیازمند تمرین و بازخورد است.',
    'هر تصمیم باید بر شواهد قابل بررسی تکیه کند.',
    'برای شناخت بهتر با کاربران گفتگو کنید.',
    'هدف خود را روشن و قابل اندازه‌گیری کنید.',
    'بازخوردها را ثبت و مسیر را اصلاح کنید.',
    'بهبود مستمر بخشی از طراحی محصول است.',
  ];
  var y = 68.0;
  for (var index = 0; index < lines.length; index++) {
    final text = lines[index];
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: const Color(0xFF24262A),
          fontSize: index == 1 ? 34 : 24,
          fontWeight: index == 1 ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
      textDirection: TextDirection.rtl,
      textAlign: index < 2 ? TextAlign.center : TextAlign.right,
    )..layout(minWidth: 596, maxWidth: 596);
    painter.paint(canvas, Offset(62, y));
    for (final match in RegExp(r'[^\s]+').allMatches(text)) {
      final boxes = painter.getBoxesForSelection(
        TextSelection(baseOffset: match.start, extentOffset: match.end),
      );
      if (boxes.isNotEmpty) {
        final box = boxes.first;
        words.add(
          PageWord(
            text: match.group(0)!,
            box: PageBox(
              ((box.left + 62) / 720).clamp(0, 1).toDouble(),
              ((box.top + y) / 1000).clamp(0, 1).toDouble(),
              ((box.right + 62) / 720).clamp(0, 1).toDouble(),
              ((box.bottom + y) / 1000).clamp(0, 1).toDouble(),
            ),
          ),
        );
      }
    }
    y += index == 1 ? 90 : 68;
    painter.dispose();
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(720, 1000);
  picture.dispose();
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return FixturePage(bytes!.buffer.asUint8List(), words);
  } finally {
    image.dispose();
  }
}

/// Test-only adapter; persistence is represented by this shared fixture store.
final class FixtureDocumentAccess implements DocumentAccess {
  FixtureDocumentAccess(this.fixture);
  final FixturePage fixture;
  final marks = <ReaderMark>[];
  final sessions = <FixtureDocument>[];
  int page = 1;
  bool tampered = false;
  bool deny = false;
  bool failSave = false;
  LessonRef? wrongLesson;

  @override
  Future<AuthorizedDocument> authorize(LessonRef lesson) async {
    if (deny || lesson != readerLesson) {
      throw const DocumentFailure(DocumentProblem.denied);
    }
    final source = FixtureDocument(this, wrongLesson ?? lesson);
    sessions.add(source);
    return source;
  }
}

final class FixtureDocument implements AuthorizedDocument {
  FixtureDocument(this.owner, LessonRef lesson)
    : info = DocumentInfo(
        lesson: lesson,
        revision: 'synthetic-revision',
        watermark: 'GR8 REVIEW',
        pages: [owner.fixture.reference(1), owner.fixture.reference(2)],
        chapters: const [DocumentChapter('مقدمات', 1)],
      );
  final FixtureDocumentAccess owner;
  final events = StreamController<DocumentProblem>.broadcast();
  bool closed = false;
  Completer<List<PageWord>>? secondPageWords;
  @override
  final DocumentInfo info;
  @override
  DateTime expiresAt = DateTime.now().add(const Duration(minutes: 5));
  @override
  Stream<DocumentProblem> get invalidations => events.stream;
  @override
  Stream<List<int>> readPage(int number) async* {
    if (closed) throw const DocumentFailure(DocumentProblem.denied);
    final bytes = Uint8List.fromList(owner.fixture.bytes);
    if (owner.tampered) bytes[bytes.length - 1] ^= 1;
    yield bytes;
  }

  @override
  Future<List<PageWord>> readWords(int number) async {
    if (number == 1) return owner.fixture.words;
    return secondPageWords == null ? const [] : await secondPageWords!.future;
  }

  @override
  Future<ReaderSnapshot> readSnapshot() async =>
      ReaderSnapshot(page: owner.page, marks: owner.marks);
  @override
  Future<void> putMark(ReaderMark mark) async {
    if (owner.failSave) {
      throw const DocumentFailure(DocumentProblem.unavailable);
    }
    owner.marks.removeWhere((value) => value.id == mark.id);
    owner.marks.add(mark);
  }

  @override
  Future<void> deleteMark(String id) async =>
      owner.marks.removeWhere((mark) => mark.id == id);
  @override
  Future<void> savePage(int number) async {
    owner.page = number;
  }

  @override
  Future<void> renew() async {
    expiresAt = DateTime.now().add(const Duration(minutes: 5));
  }

  @override
  Future<void> close() async {
    if (closed) return;
    closed = true;
    await events.close();
  }
}
