import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Experimental spatial carrier. A marker is an opaque 128-bit value, not
/// a user identifier, credential, or proof of attribution.
class StaticProtectionTile {
  StaticProtectionTile({required this.optical, String? markerHex})
    : _marker = _parseMarker(markerHex);

  static const width = 256;
  static const height = 128;
  static const cellSize = 8;
  static const _columns = width ~/ cellSize;

  final bool optical;
  final List<int>? _marker;

  static List<int>? _parseMarker(String? value) {
    if (value == null) return null;
    if (!RegExp(r'^[0-9a-fA-F]{32}$').hasMatch(value)) {
      throw ArgumentError('Expected an opaque 128-bit hexadecimal marker.');
    }
    return List.generate(
      16,
      (i) => int.parse(value.substring(i * 2, i * 2 + 2), radix: 16),
      growable: false,
    );
  }

  // Original block glyphs; foreground and background use different carriers
  // with the same light/dark pixel count in every complete microcell.
  static const _glyphs = [
    ['01110', '10000', '10000', '10111', '10001', '10001', '01110'],
    ['11110', '10001', '10001', '11110', '10100', '10010', '10001'],
    ['01110', '10001', '10001', '01110', '10001', '10001', '01110'],
  ];

  bool _isGlyph(int column, int row) {
    final x = column - 7;
    if (x < 0 || x >= 17 || row >= 7 || x % 6 == 5) return false;
    return _glyphs[x ~/ 6][row][x % 6] == '1';
  }

  /// 0 is transparent; 1 and 2 are the two equal-area carrier levels.
  /// This is a source-domain reference, not a camera-domain decoder.
  int sample(int x, int y) {
    if (x < 0 || x >= width || y < 0 || y >= height) {
      throw RangeError('Outside the experimental tile.');
    }
    final column = x ~/ cellSize;
    final row = y ~/ cellSize;
    if (row < 8) {
      if (!optical) return 0;
      final horizontal = _isGlyph(column, row);
      return (horizontal ? y : x).isEven ? 2 : 1;
    }
    final marker = _marker;
    if (marker == null) return 0;
    final bitIndex = ((row - 8) * _columns + column) % 128;
    final bit = (marker[bitIndex ~/ 8] >> (7 - bitIndex % 8)) & 1;
    return ((x + bit).isEven) ? 2 : 1;
  }

  ui.Image render() {
    // Render once per configuration; the compositor repeats the same image.
    // Strength is an experimental constant, not an accepted visual limit.
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final dark = ui.Paint()..color = const ui.Color(0x04000000);
    final light = ui.Paint()..color = const ui.Color(0x04FFFFFF);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final value = sample(x, y);
        if (value == 0) continue;
        canvas.drawRect(
          ui.Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
          value == 1 ? dark : light,
        );
      }
    }
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync(width, height);
    } finally {
      picture.dispose();
    }
  }
}

/// Opt-in proof surface. No production route enables this widget.
class ExperimentalProtectionOverlay extends StatefulWidget {
  const ExperimentalProtectionOverlay({
    this.optical = false,
    this.markerHex,
    super.key,
  });

  final bool optical;
  final String? markerHex;

  @override
  State<ExperimentalProtectionOverlay> createState() =>
      _ExperimentalProtectionOverlayState();
}

class _ExperimentalProtectionOverlayState
    extends State<ExperimentalProtectionOverlay> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    _replaceImage();
  }

  @override
  void didUpdateWidget(covariant ExperimentalProtectionOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.optical != widget.optical ||
        oldWidget.markerHex != widget.markerHex) {
      _replaceImage();
    }
  }

  void _replaceImage() {
    final next = widget.optical || widget.markerHex != null
        ? StaticProtectionTile(
            optical: widget.optical,
            markerHex: widget.markerHex,
          ).render()
        : null;
    final previous = _image;
    _image = next;
    // The old render object may still reference the image until this frame ends.
    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: RawImage(
            image: image,
            scale: MediaQuery.devicePixelRatioOf(context),
            fit: BoxFit.none,
            alignment: Alignment.topLeft,
            repeat: ImageRepeat.repeat,
            filterQuality: ui.FilterQuality.none,
          ),
        ),
      ),
    );
  }
}
