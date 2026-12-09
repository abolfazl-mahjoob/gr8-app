import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/tokens/brand_assets.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../domain/library.dart';

/// Native projection of the deployed GR8 /app course-cover geometry.
/// The server provides the category; unknown categories are neutral.
class CourseCover extends StatelessWidget {
  const CourseCover({
    required this.course,
    required this.height,
    this.radius = 13,
    super.key,
  });

  final LibraryCourse course;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground, code, glyph) = switch (course.coverKind) {
      CourseCoverKind.technology => (
        const Color(0xFFEEF2FF),
        const Color(0xFF0047FF),
        'GR8 / TECH',
        Gr8Glyph.code,
      ),
      CourseCoverKind.language => (
        const Color(0xFFE4ECFF),
        const Color(0xFF234AA7),
        'GR8 / LANGUAGE',
        Gr8Glyph.globe,
      ),
      CourseCoverKind.design => (
        const Color(0xFFFFF6D8),
        const Color(0xFF795300),
        'GR8 / DESIGN',
        Gr8Glyph.palette,
      ),
      null => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
        'GR8',
        Gr8Glyph.bookOpen,
      ),
    };
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = MediaQuery.sizeOf(context).width >= 768;
              final label = course.categoryLabel;
              final symbolSize = wide ? 70.0 : 56.0;
              return DecoratedBox(
                decoration: BoxDecoration(color: background),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      top: 10,
                      right: 10,
                      width: (constraints.maxWidth - 64)
                          .clamp(0.0, double.infinity)
                          .toDouble(),
                      child: Text(
                        code,
                        textDirection: TextDirection.ltr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: foreground,
                          fontSize: 10,
                          height: 1.3,
                          letterSpacing: .7,
                          fontWeight: FontWeight.w700,
                          fontFamily: BrandAssets.enabled
                              ? BrandAssets.numberFamily
                              : null,
                        ),
                      ),
                    ),
                    CustomPaint(painter: _CoverLines(foreground)),
                    Center(
                      child: Container(
                        width: symbolSize,
                        height: symbolSize,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: BrandColors.surface,
                          border: Border.all(color: foreground),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Gr8Icon(
                          glyph,
                          size: wide ? 38 : 30,
                          color: foreground,
                        ),
                      ),
                    ),
                    if (label != null)
                      PositionedDirectional(
                        bottom: 10,
                        end: 10,
                        width: constraints.maxWidth * .45,
                        child: Text(
                          label,
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: foreground,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CoverLines extends CustomPainter {
  const _CoverLines(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: .13)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final diameter = size.width * .75;
    final center = size.center(Offset(diameter * .24, diameter * .35));
    canvas.drawCircle(center, diameter / 2, paint);
    canvas.drawCircle(center, diameter * .35, paint);
  }

  @override
  bool shouldRepaint(_CoverLines oldDelegate) => oldDelegate.color != color;
}
