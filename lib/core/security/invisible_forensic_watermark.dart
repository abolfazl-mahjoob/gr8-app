import 'package:flutter/widgets.dart';

import 'static_protection_texture.dart';

/// Sparse, balanced pixel-pair experiment. Only an opaque synthetic marker
/// is supported by this proof; no account or phone number belongs here.
class InvisibleForensicTile extends StaticProtectionTexture {
  InvisibleForensicTile(String markerHex) : _marker = _parse(markerHex);

  final List<int> _marker;

  @override
  int get width => 256;
  @override
  int get height => 256;

  static List<int> _parse(String value) {
    if (!RegExp(r'^[0-9a-fA-F]{32}$').hasMatch(value)) {
      throw ArgumentError('Expected an opaque 128-bit hexadecimal marker.');
    }
    return List.generate(
      16,
      (i) => int.parse(value.substring(i * 2, i * 2 + 2), radix: 16),
      growable: false,
    );
  }

  @override
  int sample(int x, int y) {
    if (x < 0 || x >= width || y < 0 || y >= height) {
      throw RangeError('Outside forensic tile.');
    }
    // Each 16x16 cell contains one balanced pair. Two copies of the
    // marker occupy disjoint cells; fixed permutation spreads bit positions.
    if (y % 16 != 7 || (x % 16 != 7 && x % 16 != 8)) return 0;
    final cell = (y ~/ 16) * 16 + x ~/ 16;
    final index = (cell * 53 + 19) % 128;
    final bit = (_marker[index ~/ 8] >> (7 - index % 8)) & 1;
    return (x % 16 == 7) == (bit == 1) ? 2 : 1;
  }
}

class InvisibleForensicWatermarkLayer extends StatefulWidget {
  const InvisibleForensicWatermarkLayer({
    required this.markerHex,
    super.key,
  });

  final String markerHex;

  @override
  State<InvisibleForensicWatermarkLayer> createState() =>
      _InvisibleForensicWatermarkLayerState();
}

class _InvisibleForensicWatermarkLayerState
    extends State<InvisibleForensicWatermarkLayer> {
  late InvisibleForensicTile _texture;

  @override
  void initState() {
    super.initState();
    _texture = InvisibleForensicTile(widget.markerHex);
  }

  @override
  void didUpdateWidget(covariant InvisibleForensicWatermarkLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.markerHex != widget.markerHex) {
      _texture = InvisibleForensicTile(widget.markerHex);
    }
  }

  @override
  Widget build(BuildContext context) =>
      StaticProtectionSurface(texture: _texture);
}
