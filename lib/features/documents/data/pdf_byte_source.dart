import 'dart:async';
import 'dart:typed_data';

import '../domain/document.dart';

/// The approved adapter owns the signed immutable layout, exact identity,
/// separate PDF key/Edge grants and authenticated block decryption. Returned
/// bytes are owned by this caller and may be cleared. No URL or raw key here.
/// This is an application port, not the backend's future wire format.
abstract interface class AuthorizedPdfBytes {
  PdfBinding get binding;
  int get length;
  int get blockSize;
  DateTime get expiresAt;
  Stream<DocumentProblem> get invalidations;
  Future<Uint8List> readVerifiedBlock(int index);
  Future<void> close();
}

/// One document-scoped read callback for PDFium's openCustom. No disk cache,
/// no whole-document allocation, no unauthenticated partial delivery.
final class BoundedPdfReader {
  BoundedPdfReader(this._source, PdfBinding expected)
    : binding = expected,
      length = _source.length,
      blockSize = _source.blockSize {
    if (!validPdfBinding(binding) ||
        _source.binding != binding ||
        length < 1 ||
        length > 128 * 1024 * 1024 ||
        blockSize < 4096 ||
        blockSize > 256 * 1024 ||
        !DateTime.now().isBefore(_source.expiresAt)) {
      throw const DocumentFailure(DocumentProblem.denied);
    }
    _subscription = _source.invalidations.listen(
      invalidate,
      onError: (Object _) => invalidate(DocumentProblem.unavailable),
      onDone: () => invalidate(DocumentProblem.unavailable),
    );
  }

  final AuthorizedPdfBytes _source;
  final PdfBinding binding;
  final int length;
  final int blockSize;
  late final StreamSubscription<DocumentProblem> _subscription;
  final _events = StreamController<DocumentProblem>.broadcast();
  DocumentProblem? _problem;
  Future<void>? _closing;
  bool _reading = false;
  DocumentProblem? get problem => _problem;
  Stream<DocumentProblem> get invalidations => _events.stream;

  void ensureOpen() {
    if (_problem != null) throw DocumentFailure(_problem!);
    if (_source.binding != binding ||
        _source.length != length ||
        _source.blockSize != blockSize) {
      invalidate(DocumentProblem.denied);
      throw const DocumentFailure(DocumentProblem.denied);
    }
    if (!DateTime.now().isBefore(_source.expiresAt)) {
      invalidate(DocumentProblem.expired);
      throw const DocumentFailure(DocumentProblem.expired);
    }
  }

  void invalidate(DocumentProblem problem) {
    if (_problem != null) return;
    _problem = problem;
    _events.add(problem);
    unawaited(close().catchError((Object _) {}));
  }

  /// Return 0 on any failure rather than throwing across the FFI callback.
  /// The renderer must call ensureOpen after each engine operation.
  Future<int> read(Uint8List buffer, int position, int size) async {
    if (_reading ||
        position < 0 ||
        size < 1 ||
        size > 4 * 1024 * 1024 ||
        size > buffer.length ||
        position > length ||
        size > length - position) {
      buffer.fillRange(0, size.clamp(0, buffer.length).toInt(), 0);
      invalidate(DocumentProblem.corrupt);
      return 0;
    }
    _reading = true;
    final clock = Stopwatch()..start();
    var copied = 0;
    try {
      ensureOpen();
      while (copied < size) {
        final absolute = position + copied;
        final index = absolute ~/ blockSize;
        final offset = absolute % blockSize;
        final expected = (length - index * blockSize)
            .clamp(1, blockSize)
            .toInt();
        final remaining = const Duration(seconds: 20) - clock.elapsed;
        if (remaining <= Duration.zero) {
          throw const DocumentFailure(DocumentProblem.unavailable);
        }
        final pending = _source.readVerifiedBlock(index);
        // A timed-out adapter may still finish; discard its late plaintext.
        var timedOut = false;
        final block = await pending
            .then((bytes) {
              if (timedOut) bytes.fillRange(0, bytes.length, 0);
              return bytes;
            })
            .timeout(
              remaining,
              onTimeout: () {
                timedOut = true;
                throw const DocumentFailure(DocumentProblem.unavailable);
              },
            );
        try {
          ensureOpen();
          if (block.length != expected || offset >= block.length) {
            throw const DocumentFailure(DocumentProblem.corrupt);
          }
          final count = (size - copied).clamp(1, block.length - offset).toInt();
          buffer.setRange(copied, copied + count, block, offset);
          copied += count;
        } finally {
          block.fillRange(0, block.length, 0);
        }
      }
      ensureOpen();
      return copied;
    } on DocumentFailure catch (failure) {
      invalidate(failure.problem);
    } catch (_) {
      invalidate(DocumentProblem.unavailable);
    } finally {
      _reading = false;
      if (_problem != null) buffer.fillRange(0, size, 0);
    }
    return 0;
  }

  Future<void> close() {
    _problem ??= DocumentProblem.unavailable;
    return _closing ??= _close();
  }

  Future<void> _close() async {
    try {
      await Future.wait<void>([_subscription.cancel(), _source.close()]);
    } finally {
      unawaited(_events.close());
    }
  }
}
