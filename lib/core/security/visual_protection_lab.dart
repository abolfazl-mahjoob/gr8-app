import 'package:flutter/material.dart';

import 'invisible_forensic_watermark.dart';
import 'optical_protection.dart';
import 'static_protection_texture.dart';

/// Disposable demo-only controls. Never promote this module to production.
enum LabPattern { original, horizontal, vertical, checker, multi }

typedef LabSettings = ({
  bool optical,
  bool forensic,
  double strength,
  int pixel,
  LabPattern pattern,
  bool slide,
});

class VisualProtectionLabController extends ValueNotifier<LabSettings> {
  VisualProtectionLabController()
    : super((
        optical: false,
        forensic: false,
        strength: 1.5,
        pixel: 1,
        pattern: LabPattern.original,
        slide: false,
      ));

  void update({
    bool? optical,
    bool? forensic,
    double? strength,
    int? pixel,
    LabPattern? pattern,
    bool? slide,
  }) {
    value = (
      optical: optical ?? value.optical,
      forensic: forensic ?? value.forensic,
      strength: (strength ?? value.strength).clamp(0, 10).toDouble(),
      pixel: (pixel ?? value.pixel).clamp(1, 4).toInt(),
      pattern: pattern ?? value.pattern,
      slide: slide ?? value.slide,
    );
  }

  void baseline() => update(optical: false, forensic: false);

  void original() => update(
    optical: true,
    forensic: true,
    strength: 1.5,
    pixel: 1,
    pattern: LabPattern.original,
  );
}

/// Static, balanced spatial patterns only. No temporal brightness changes.
class LabOpticalTile extends StaticProtectionTexture {
  const LabOpticalTile(this.pattern, this.pixel, this.alphaValue);

  final LabPattern pattern;
  final int pixel;
  final int alphaValue;

  @override
  int get alpha => alphaValue;

  @override
  int get width => pattern == LabPattern.original ? 256 : 96;

  @override
  int get height => pattern == LabPattern.original ? 128 : 96;

  @override
  int sample(int x, int y) {
    final a = x ~/ pixel;
    final b = y ~/ pixel;
    final light = switch (pattern) {
      LabPattern.original => const OpticalProtectionTile().sample(x, y) == 2,
      LabPattern.horizontal => b.isEven,
      LabPattern.vertical => a.isEven,
      LabPattern.checker => (a + b).isEven,
      LabPattern.multi =>
        x < 48
            ? (y < 48 ? a.isEven : (b ~/ 2).isEven)
            : (y < 48 ? b.isEven : (a ~/ 2).isEven),
    };
    return light ? 2 : 1;
  }

  @override
  bool operator ==(Object other) =>
      other is LabOpticalTile &&
      other.pattern == pattern &&
      other.pixel == pixel &&
      other.alphaValue == alphaValue;

  @override
  int get hashCode => Object.hash(pattern, pixel, alphaValue);
}

class VisualProtectionLabSurface extends StatelessWidget {
  const VisualProtectionLabSurface({required this.controller, super.key});

  final VisualProtectionLabController controller;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ValueListenableBuilder<LabSettings>(
      valueListenable: controller,
      builder: (context, settings, _) => Stack(
        fit: StackFit.expand,
        children: [
          if (settings.slide) const _ReferenceSlide(),
          if (settings.optical && settings.strength > 0)
            StaticProtectionSurface(
              texture: LabOpticalTile(
                settings.pattern,
                settings.pixel,
                (settings.strength * 255 / 100).round(),
              ),
            ),
          if (settings.forensic)
            const InvisibleForensicWatermarkLayer(
              markerHex: '0123456789abcdef0123456789abcdef',
            ),
        ],
      ),
    ),
  );
}

class _ReferenceSlide extends StatelessWidget {
  const _ReferenceSlide();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Color(0xFFF7F7F7),
    child: FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 640,
        height: 360,
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'GR8 | Reference slide',
                style: TextStyle(color: Colors.black, fontSize: 28),
              ),
              SizedBox(height: 18),
              Text(
                'نمونه متن آموزشی فارسی و English 1234567890',
                textDirection: TextDirection.rtl,
                style: TextStyle(color: Colors.black, fontSize: 19),
              ),
              SizedBox(height: 16),
              Text(
                'Fine text: contrast, edges and camera readability. '
                'Repeated reference 0123456789.',
                style: TextStyle(color: Colors.black, fontSize: 12),
              ),
              SizedBox(height: 18),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: ColoredBox(color: Color(0xFF202020))),
                    Expanded(child: ColoredBox(color: Color(0xFF808080))),
                    Expanded(child: ColoredBox(color: Color(0xFFFFFFFF))),
                    Expanded(child: ColoredBox(color: Color(0xFF2457D6))),
                    Expanded(child: ColoredBox(color: Color(0xFFCF4141))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class VisualProtectionLabControls extends StatefulWidget {
  const VisualProtectionLabControls({
    required this.controller,
    required this.maxWidth,
    required this.maxHeight,
    super.key,
  });

  final VisualProtectionLabController controller;
  final double maxWidth;
  final double maxHeight;

  @override
  State<VisualProtectionLabControls> createState() =>
      _VisualProtectionLabControlsState();
}

class _VisualProtectionLabControlsState
    extends State<VisualProtectionLabControls> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Theme(
    data: ThemeData.dark(useMaterial3: true),
    child: Builder(builder: _buildControls),
  );

  Widget _buildControls(BuildContext context) {
    if (!_open) {
      return Material(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(8),
        child: IconButton(
          key: const Key('visual-lab-open'),
          tooltip: 'Visual Protection Lab',
          onPressed: () => setState(() => _open = true),
          icon: const Icon(Icons.science_outlined, color: Colors.white),
        ),
      );
    }
    final controller = widget.controller;
    return SizedBox(
      width: widget.maxWidth.clamp(0, 320).toDouble(),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        child: Material(
          color: const Color(0xFF151B29),
          borderRadius: BorderRadius.circular(8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: Text('Visual Protection Lab'),
                    ),
                  ),
                  IconButton(
                    key: const Key('visual-lab-close'),
                    tooltip: 'Close lab',
                    onPressed: () => setState(() => _open = false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(8),
                  child: ValueListenableBuilder<LabSettings>(
                    valueListenable: controller,
                    builder: (context, settings, _) => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SwitchListTile(
                          key: const Key('lab-optical'),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Optical Protection'),
                          value: settings.optical,
                          onChanged: (v) => controller.update(optical: v),
                        ),
                        Text(
                          'Intensity: ${settings.strength.toStringAsFixed(1)}%',
                        ),
                        Slider(
                          key: const Key('lab-strength'),
                          min: 0,
                          max: 10,
                          divisions: 20,
                          value: settings.strength,
                          onChanged: settings.optical
                              ? (v) => controller.update(strength: v)
                              : null,
                        ),
                        DropdownButton<LabPattern>(
                          key: const Key('lab-pattern'),
                          isExpanded: true,
                          value: settings.pattern,
                          items: [
                            for (final pattern in LabPattern.values)
                              DropdownMenuItem(
                                value: pattern,
                                child: Text(pattern.name),
                              ),
                          ],
                          onChanged: settings.optical
                              ? (v) => controller.update(pattern: v)
                              : null,
                        ),
                        Text('Physical pixel scale: ${settings.pixel} px'),
                        Slider(
                          key: const Key('lab-pixel'),
                          min: 1,
                          max: 4,
                          divisions: 3,
                          value: settings.pixel.toDouble(),
                          onChanged:
                              settings.optical &&
                                  settings.pattern != LabPattern.original
                              ? (v) => controller.update(pixel: v.round())
                              : null,
                        ),
                        SwitchListTile(
                          key: const Key('lab-forensic'),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Forensic marker'),
                          value: settings.forensic,
                          onChanged: (v) => controller.update(forensic: v),
                        ),
                        SwitchListTile(
                          key: const Key('lab-slide'),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Reference text / slide'),
                          value: settings.slide,
                          onChanged: (v) => controller.update(slide: v),
                        ),
                        OutlinedButton(
                          key: const Key('lab-baseline'),
                          onPressed: controller.baseline,
                          child: const Text('Baseline: both off'),
                        ),
                        OutlinedButton(
                          onPressed: controller.original,
                          child: const Text('Original demo preset'),
                        ),
                        const Text(
                          'Static experiment. Close panel before recording. '
                          'Stop if viewing becomes uncomfortable.',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
