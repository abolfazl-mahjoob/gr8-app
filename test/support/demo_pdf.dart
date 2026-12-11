// Synthetic review-only PDF authority. Not a backend protocol.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:gr8_app/features/documents/data/pdfium_document.dart';
import 'package:gr8_app/features/documents/domain/document.dart';
import 'package:gr8_app/features/library/domain/library.dart';

import '../features/documents/document_fixture.dart' show readerLesson;

const _binding = (
  account: 'demo-account',
  device: 'demo-device',
  lesson: readerLesson,
  asset: 'demo-pdf',
  generation: 'demo-pdf-v1',
  revision: 'demo-native-pdf-v1',
);

final class DemoPdfAccess implements DocumentAccess {
  final marks = <ReaderMark>[];
  int page = 1;

  @override
  Future<AuthorizedDocument> authorize(LessonRef lesson) async {
    if (lesson != readerLesson) {
      throw const DocumentFailure(DocumentProblem.denied);
    }
    final asset = await rootBundle.load('assets/demo/documents/sample.pdf');
    final bytes = Uint8List.fromList(
      asset.buffer.asUint8List(asset.offsetInBytes, asset.lengthInBytes),
    );
    final authority = await _DemoPdfAuthority.create(this, bytes);
    return PdfiumDocument.open(authority, _binding);
  }
}

final class _DemoPdfAuthority implements NativePdfAuthority {
  _DemoPdfAuthority(this.owner, this.length, this._key, this._blocks);
  final DemoPdfAccess owner;
  final SecretKey _key;
  final List<SecretBox> _blocks;
  static const _size = 16384;
  static final _cipher = AesGcm.with256bits();
  final _events = StreamController<DocumentProblem>.broadcast();
  bool _closed = false;
  @override
  final int length;
  @override
  int get blockSize => _size;
  @override
  PdfBinding get binding => _binding;
  @override
  String get watermark => 'GR8 DEMO OFFLINE';
  @override
  DateTime expiresAt = DateTime.now().add(const Duration(hours: 1));
  @override
  Stream<DocumentProblem> get invalidations => _events.stream;

  static List<int> _aad(int index, int length) =>
      utf8.encode(jsonEncode([_binding.revision, index, length]));

  static Future<_DemoPdfAuthority> create(
    DemoPdfAccess owner,
    Uint8List bytes,
  ) async {
    final key = await _cipher.newSecretKey();
    final blocks = <SecretBox>[];
    try {
      for (var offset = 0; offset < bytes.length; offset += _size) {
        final end = (offset + _size).clamp(0, bytes.length).toInt();
        blocks.add(
          await _cipher.encrypt(
            Uint8List.sublistView(bytes, offset, end),
            secretKey: key,
            nonce: _cipher.newNonce(),
            aad: _aad(blocks.length, bytes.length),
          ),
        );
      }
      return _DemoPdfAuthority(owner, bytes.length, key, blocks);
    } finally {
      bytes.fillRange(0, bytes.length, 0);
    }
  }

  void _check() {
    if (_closed || !DateTime.now().isBefore(expiresAt)) {
      throw const DocumentFailure(DocumentProblem.denied);
    }
  }

  @override
  Future<Uint8List> readVerifiedBlock(int index) async {
    _check();
    if (index < 0 || index >= _blocks.length) {
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
    final bytes = Uint8List.fromList(
      await _cipher.decrypt(
        _blocks[index],
        secretKey: _key,
        aad: _aad(index, length),
      ),
    );
    if (_closed || !DateTime.now().isBefore(expiresAt)) {
      bytes.fillRange(0, bytes.length, 0);
      throw const DocumentFailure(DocumentProblem.denied);
    }
    return bytes;
  }

  @override
  Future<ReaderSnapshot> readSnapshot() async {
    _check();
    return ReaderSnapshot(page: owner.page, marks: owner.marks);
  }

  @override
  Future<void> putMark(ReaderMark mark) async {
    _check();
    owner.marks.removeWhere((value) => value.id == mark.id);
    owner.marks.add(mark);
  }

  @override
  Future<void> deleteMark(String id) async {
    _check();
    owner.marks.removeWhere((mark) => mark.id == id);
  }

  @override
  Future<void> savePage(int number) async {
    _check();
    owner.page = number;
  }

  @override
  Future<void> renew() async {
    _check();
    expiresAt = DateTime.now().add(const Duration(hours: 1));
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _blocks.clear();
    await _events.close();
  }
}
