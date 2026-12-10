import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Shared rendering primitive; each caller owns its own independent texture.
abstract class StaticProtectionTexture {
  const StaticProtectionTexture();

  int get width;
  int get height;
  int get alpha => 4;

  /// 0 is transparent, 1 is dark and 2 is light.
  int sample(int x, int y);

  ui.Image render() {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final dark = ui.Paint()..color = ui.Color.fromARGB(alpha, 0, 0, 0);
    final light = ui.Paint()..color = ui.Color.fromARGB(alpha, 255, 255, 255);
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

/// One cached image per layer/configuration. No animation or frame callback
/// for steady-state playback. Device scale still requires installed verification.
class StaticProtectionSurface extends StatefulWidget {
  const StaticProtectionSurface({required this.texture, super.key});

  final StaticProtectionTexture texture;

  @override
  State<StaticProtectionSurface> createState() =>
      _StaticProtectionSurfaceState();
}

class _StaticProtectionSurfaceState extends State<StaticProtectionSurface> {
  late ui.Image _image;

  @override
  void initState() {
    super.initState();
    _image = widget.texture.render();
  }

  @override
  void didUpdateWidget(covariant StaticProtectionSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.texture != widget.texture) {
      final previous = _image;
      _image = widget.texture.render();
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
  }

  @override
  void dispose() {
    _image.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: RawImage(
          image: _image,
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
