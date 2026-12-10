import 'package:flutter/widgets.dart';

import 'invisible_forensic_watermark.dart';
import 'optical_protection.dart';

/// Explicitly opt-in proof. Two separate layers, independently switchable.
/// No production route enables this widget.
class ExperimentalProtectionOverlay extends StatelessWidget {
  const ExperimentalProtectionOverlay({
    this.optical = false,
    this.markerHex,
    super.key,
  });

  final bool optical;
  final String? markerHex;

  @override
  Widget build(BuildContext context) {
    final marker = markerHex;
    if (!optical && marker == null) return const SizedBox.shrink();
    return Stack(
      fit: StackFit.expand,
      children: [
        if (optical) const OpticalProtectionLayer(),
        if (marker != null) InvisibleForensicWatermarkLayer(markerHex: marker),
      ],
    );
  }
}
