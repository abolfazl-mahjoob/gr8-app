import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/documents/data/pdf_byte_source.dart';
import 'package:gr8_app/features/documents/domain/document.dart';

import 'document_fixture.dart';

const binding = (
  account: 'fixture-account',
  device: 'fixture-device',
  lesson: readerLesson,
  asset: 'fixture-pdf',
  generation: 'fixture-generation',
  revision: 'pdfium-v1-fixture',
);

class _Source implements AuthorizedPdfBytes {
  @override
  PdfBinding binding = (
    account: 'fixture-account',
    device: 'fixture-device',
    lesson: readerLesson,
    asset: 'fixture-pdf',
    generation: 'fixture-generation',
    revision: 'pdfium-v1-fixture',
  );
  @override
  final int blockSize = 4096;
  @override
  final int length = 8194;
  @override
  DateTime expiresAt = DateTime.now().add(const Duration(minutes: 5));
  final events = StreamController<DocumentProblem>.broadcast();
  final returned = <Uint8List>[];
  final reads = <int>[];
  Future<Uint8List> Function(int)? overrideRead;
  bool closed = false;

  @override
  Stream<DocumentProblem> get invalidations => events.stream;

  @override
  Future<Uint8List> readVerifiedBlock(int index) async {
    reads.add(index);
    final bytes = overrideRead == null
        ? Uint8List.fromList(List.filled(index == 2 ? 2 : blockSize, index + 1))
        : await overrideRead!(index);
    returned.add(bytes);
    return bytes;
  }

  @override
  Future<void> close() async {
    if (closed) return;
    closed = true;
    await events.close();
  }
}

void main() {
  test(
    'arbitrary bounded reads cross authenticated block boundaries',
    () async {
      final source = _Source();
      final reader = BoundedPdfReader(source, binding);
      addTearDown(reader.close);
      final buffer = Uint8List(5);
      expect(await reader.read(buffer, 4094, 5), 5);
      expect(buffer, [1, 1, 2, 2, 2]);
      expect(source.reads, [0, 1]);
      expect(
        source.returned.every((bytes) => bytes.every((byte) => byte == 0)),
        isTrue,
      );
      final tail = Uint8List(3);
      expect(await reader.read(tail, 8191, 3), 3);
      expect(tail, [2, 3, 3]);
    },
  );

  test(
    'a corrupt second block clears earlier bytes and blocks the source',
    () async {
      final source = _Source()
        ..overrideRead = (index) async =>
            Uint8List(index == 0 ? 4096 : 1)
              ..fillRange(0, index == 0 ? 4096 : 1, 7);
      final reader = BoundedPdfReader(source, binding);
      addTearDown(reader.close);
      final buffer = Uint8List(4)..fillRange(0, 4, 9);
      expect(await reader.read(buffer, 4094, 4), 0);
      expect(buffer, [0, 0, 0, 0]);
      expect(reader.problem, DocumentProblem.corrupt);
      await reader.close();
      expect(source.closed, isTrue);
    },
  );

  test(
    'revocation while a block is pending never releases late plaintext',
    () async {
      final source = _Source();
      final started = Completer<void>();
      final response = Completer<Uint8List>();
      source.overrideRead = (_) {
        started.complete();
        return response.future;
      };
      final reader = BoundedPdfReader(source, binding);
      addTearDown(reader.close);
      final buffer = Uint8List(16);
      final pending = reader.read(buffer, 0, buffer.length);
      await started.future;
      final revoked = reader.invalidations.first;
      source.events.add(DocumentProblem.denied);
      expect(await revoked, DocumentProblem.denied);
      final late = Uint8List(4096)..fillRange(0, 4096, 8);
      response.complete(late);
      expect(await pending, 0);
      expect(buffer.every((byte) => byte == 0), isTrue);
      expect(late.every((byte) => byte == 0), isTrue);
    },
  );

  test('wrong asset, expiry and out-of-range requests fail closed', () async {
    final wrong = _Source();
    addTearDown(wrong.close);
    wrong.binding = (
      account: binding.account,
      device: binding.device,
      lesson: binding.lesson,
      asset: 'wrong',
      generation: binding.generation,
      revision: binding.revision,
    );
    expect(
      () => BoundedPdfReader(wrong, binding),
      throwsA(isA<DocumentFailure>()),
    );
    final source = _Source();
    final reader = BoundedPdfReader(source, binding);
    addTearDown(reader.close);
    expect(await reader.read(Uint8List(4), 8192, 4), 0);
    expect(source.reads, isEmpty);
    final expiring = _Source();
    final expired = BoundedPdfReader(expiring, binding);
    addTearDown(expired.close);
    expiring.expiresAt = DateTime.now().subtract(const Duration(seconds: 1));
    expect(await expired.read(Uint8List(4), 0, 4), 0);
    expect(expired.problem, DocumentProblem.expired);
  });

  test(
    'native metadata cannot silently reuse raster metadata or wrong revision',
    () {
      final nativePage = DocumentPageRef.native(
        number: 1,
        width: 612,
        height: 792,
      );
      expect(nativePage.bytes, isNull);
      expect(nativePage.digest, isNull);
      expect(
        () => DocumentInfo(
          lesson: readerLesson,
          revision: 'raster-revision',
          watermark: 'fixture',
          pages: [nativePage],
          pdfBinding: binding,
        ),
        throwsA(isA<DocumentFailure>()),
      );
      expect(
        () => DocumentInfo(
          lesson: readerLesson,
          revision: binding.revision,
          watermark: 'fixture',
          pages: [nativePage],
        ),
        throwsA(isA<DocumentFailure>()),
      );
      expect(
        DocumentInfo(
          lesson: readerLesson,
          revision: binding.revision,
          watermark: 'fixture',
          pages: [nativePage],
          pdfBinding: binding,
        ).pages.single.native,
        isTrue,
      );
    },
  );
}
