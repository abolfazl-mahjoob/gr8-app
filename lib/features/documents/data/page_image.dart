import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';

import '../domain/document.dart';

/// A render capability on the existing authorized session, not a second
/// reader or a raw-file endpoint. The adapter owns native renderer lifetime.
abstract interface class NativePageRenderer {
  Future<ui.Image> renderPage(int number, int width, int height);
}

/// Bounded authenticated PNG decode. Do not write protected bytes to a file
/// or use Flutter's shared ImageCache. Caller owns/disposes the decoded image.
Future<ui.Image> readDocumentImage(
  AuthorizedDocument source,
  DocumentPageRef page, {
  int? thumbnailWidth,
  int? renderWidth,
}) async {
  if (page.native) {
    if (source is! NativePageRenderer || source.info.pdfBinding == null) {
      throw const DocumentFailure(DocumentProblem.denied);
    }
    final requested = thumbnailWidth ?? renderWidth ?? 1200;
    final ratio = page.height / page.width;
    // Conservative whole-page prototype limit. Tile rendering is a later
    // optimization after device measurements, never unbounded upscaling.
    final maxWidth = math.sqrt(20000000 / ratio).floor();
    final width = requested.clamp(1, maxWidth.clamp(1, 4096)).toInt();
    final height = (width * ratio).round().clamp(1, 20000000 ~/ width).toInt();
    final image = await (source as NativePageRenderer).renderPage(
      page.number,
      width,
      height,
    );
    if (image.width != width || image.height != height) {
      image.dispose();
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
    return image;
  }
  final expectedBytes = page.bytes!;
  final reader = StreamIterator(source.readPage(page.number));
  final bytes = BytesBuilder();
  final clock = Stopwatch()..start();
  try {
    while (true) {
      final remaining = const Duration(seconds: 25) - clock.elapsed;
      if (remaining <= Duration.zero) {
        throw const DocumentFailure(DocumentProblem.unavailable);
      }
      if (!await reader.moveNext().timeout(remaining)) break;
      final chunk = reader.current;
      if (chunk.length > expectedBytes - bytes.length) {
        throw const DocumentFailure(DocumentProblem.corrupt);
      }
      bytes.add(chunk);
    }
  } finally {
    await reader.cancel();
  }
  final data = bytes.takeBytes();
  if (data.length != expectedBytes ||
      sha256.convert(data).toString() != page.digest ||
      data.length < 24) {
    throw const DocumentFailure(DocumentProblem.corrupt);
  }
  final header = ByteData.sublistView(data);
  if (header.getUint32(0) != 0x89504e47 ||
      header.getUint32(4) != 0x0d0a1a0a ||
      header.getUint32(8) != 13 ||
      header.getUint32(12) != 0x49484452 ||
      header.getUint32(16) != page.width ||
      header.getUint32(20) != page.height) {
    throw const DocumentFailure(DocumentProblem.corrupt);
  }
  final codec = await ui.instantiateImageCodec(
    data,
    targetWidth: thumbnailWidth,
    allowUpscaling: false,
  );
  try {
    if (codec.frameCount != 1) {
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
    final frame = await codec.getNextFrame();
    final expectedWidth = thumbnailWidth != null && thumbnailWidth < page.width
        ? thumbnailWidth
        : page.width;
    final expectedHeight = (page.height * expectedWidth / page.width).round();
    if (frame.image.width != expectedWidth ||
        (frame.image.height - expectedHeight).abs() > 1) {
      frame.image.dispose();
      throw const DocumentFailure(DocumentProblem.corrupt);
    }
    return frame.image;
  } finally {
    codec.dispose();
  }
}
