import 'package:flutter/widgets.dart';

import 'static_protection_texture.dart';

/// Static camera-reveal text experiment, with no identity data.
class OpticalProtectionTile extends StaticProtectionTexture {
  const OpticalProtectionTile();

  @override
  int get width => 256;
  @override
  int get height => 128;

  static const _glyphs = [
    ['01110', '10000', '10000', '10111', '10001', '10001', '01110'],
    ['11110', '10001', '10001', '11110', '10100', '10010', '10001'],
    ['01110', '10001', '10001', '01110', '10001', '10001', '01110'],
  ];

  bool _isGlyph(int column, int row) {
    final x = column - 7;
    final y = row - 4;
    if (x < 0 || x >= 17 || y < 0 || y >= 7 || x % 6 == 5) {
      return false;
    }
    return _glyphs[x ~/ 6][y][x % 6] == '1';
  }

  @override
  int sample(int x, int y) {
    if (x < 0 || x >= width || y < 0 || y >= height) {
      throw RangeError('Outside optical tile.');
    }
    // Same average coverage in every complete 8x8 cell. The glyph is
    // encoded in carrier orientation, not a directly drawn text color.
    final horizontal = _isGlyph(x ~/ 8, y ~/ 8);
    return (horizontal ? y : x).isEven ? 2 : 1;
  }
}

class OpticalProtectionLayer extends StatelessWidget {
  const OpticalProtectionLayer({super.key});

  @override
  Widget build(BuildContext context) =>
      const StaticProtectionSurface(texture: OpticalProtectionTile());
}
