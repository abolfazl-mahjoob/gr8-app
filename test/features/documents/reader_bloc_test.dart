import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/documents/domain/document.dart';
import 'package:gr8_app/features/documents/presentation/reader_bloc.dart';

import 'document_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixturePage fixture;
  setUpAll(() async {
    fixture = await createReaderFixture();
  });

  test(
    'actual PNG decode, search, highlights, underline, ink, notes and resume',
    () async {
      final access = FixtureDocumentAccess(fixture);
      final library = ReaderLibrary();
      final bloc = ReaderBloc(library, access, readerLesson);
      addTearDown(bloc.close);
      await bloc.start();
      expect(bloc.state.stage, ReaderStage.ready);
      expect(bloc.state.image?.width, 720);
      expect(bloc.state.words, isNotEmpty);
      final hits = await bloc.search('مدیریت محصول');
      expect(hits.complete, isTrue);
      expect(hits.hits, isNotEmpty);
      final variant = await bloc.search('مُديريت   محصول');
      expect(variant.complete, isTrue);
      expect(
        variant.hits.map((hit) => (hit.page, hit.first, hit.last)),
        hits.hits.map((hit) => (hit.page, hit.first, hit.last)),
      );
      await bloc.mark(
        MarkKind.highlight,
        color: MarkColor.green,
        first: 0,
        last: 1,
      );
      expect(bloc.state.marks.single.boxes.length, 2);
      await bloc.mark(MarkKind.underline, first: 1, last: 1);
      await bloc.mark(
        MarkKind.note,
        first: 0,
        last: 1,
        note: 'یادداشت آزمایشی',
      );
      await bloc.mark(MarkKind.bookmark);
      await bloc.mark(
        MarkKind.ink,
        points: [ReaderPoint(0.1, 0.1), ReaderPoint(0.2, 0.2)],
      );
      expect(bloc.state.marks.length, 5);
      final note = bloc.state.marks.singleWhere(
        (mark) => mark.kind == MarkKind.note,
      );
      await bloc.editNote(note.id, 'یادداشت ویرایش‌شده');
      expect(
        bloc.state.marks.singleWhere((mark) => mark.id == note.id).note,
        'یادداشت ویرایش‌شده',
      );
      final preview = await bloc.preview(2, () => true);
      expect(preview?.width, 112);
      preview?.dispose();
      access.failSave = true;
      await bloc.mark(MarkKind.note, note: 'not persisted');
      expect(bloc.state.saveFailed, isTrue);
      expect(bloc.state.marks.length, 5);
      access.failSave = false;
      await bloc.remove(bloc.state.marks.first.id);
      expect(bloc.state.marks.length, 4);
      await bloc.goTo(2);
      expect(bloc.state.words, isEmpty);
      expect(access.page, 2);
      await bloc.close();
      final reopened = ReaderBloc(library, access, readerLesson);
      addTearDown(reopened.close);
      await reopened.start();
      expect(reopened.state.page, 2);
      expect(reopened.state.marks.length, 4);
    },
  );

  test('reject corrupt image and mismatched resource', () async {
    final access = FixtureDocumentAccess(fixture)..tampered = true;
    final bloc = ReaderBloc(ReaderLibrary(), access, readerLesson);
    addTearDown(bloc.close);
    await bloc.start();
    expect(bloc.state.problem, DocumentProblem.corrupt);
    expect(bloc.state.image, isNull);
    access.tampered = false;
    access.wrongLesson = videoLesson;
    final wrong = ReaderBloc(ReaderLibrary(), access, readerLesson);
    addTearDown(wrong.close);
    await wrong.start();
    expect(wrong.state.problem, DocumentProblem.denied);
    expect(wrong.state.image, isNull);
  });

  test(
    'deny before opening source and clear content immediately on invalidation',
    () async {
      final access = FixtureDocumentAccess(fixture);
      final library = ReaderLibrary()..denied = true;
      final denied = ReaderBloc(library, access, readerLesson);
      addTearDown(denied.close);
      await denied.start();
      expect(denied.state.problem, DocumentProblem.denied);
      expect(access.sessions, isEmpty);
      library.denied = false;
      final bloc = ReaderBloc(library, access, readerLesson);
      addTearDown(bloc.close);
      await bloc.start();
      final blocked = bloc.stream.firstWhere(
        (state) => state.stage == ReaderStage.blocked,
      );
      access.sessions.single.events.add(DocumentProblem.expired);
      expect((await blocked).image, isNull);
      expect(bloc.state.words, isEmpty);
      expect(bloc.state.marks, isEmpty);
      await bloc.goTo(2);
      expect(bloc.state.stage, ReaderStage.blocked);
    },
  );

  test(
    'cancelled search cannot return prior partial text on read error',
    () async {
      final access = FixtureDocumentAccess(fixture);
      final bloc = ReaderBloc(ReaderLibrary(), access, readerLesson);
      addTearDown(bloc.close);
      await bloc.start();
      final pending = Completer<List<PageWord>>();
      access.sessions.single.secondPageWords = pending;
      final search = bloc.search('مدیریت محصول');
      bloc.cancelSearch();
      pending.completeError(StateError('synthetic read failure'));
      final result = await search;
      expect(result.hits, isEmpty);
      expect(result.complete, isFalse);
      expect(bloc.state.stage, ReaderStage.ready);
    },
  );

  test('native spread pairs pages and omits the unmatched final page', () {
    expect(facingPageNumber(1, 5), 2);
    expect(facingPageNumber(2, 5), 1);
    expect(facingPageNumber(3, 5), 4);
    expect(facingPageNumber(4, 5), 3);
    expect(facingPageNumber(5, 5), isNull);
    expect(facingPageNumber(0, 5), isNull);
    expect(facingPageNumber(6, 5), isNull);
  });

  test('reject invalid normalized geometry and mark ranges', () {
    expect(() => PageBox(-1, 0, 1, 1), throwsA(isA<DocumentFailure>()));
    expect(
      () => ReaderMark(id: 'fixture', page: 1, kind: MarkKind.highlight),
      throwsA(isA<DocumentFailure>()),
    );
  });
}
