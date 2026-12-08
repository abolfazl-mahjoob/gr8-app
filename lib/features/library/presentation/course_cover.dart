import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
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
              final small = constraints.maxWidth < 110;
              final label = course.categoryLabel;
              final textStyle = TextStyle(
                color: foreground,
                fontSize: small ? 9 : 12,
                fontWeight: FontWeight.w700,
              );
              return DecoratedBox(
                decoration: BoxDecoration(color: background),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(painter: _CoverLines(foreground)),
                    Center(
                      child: Gr8Icon(
                        glyph,
                        size: small ? 32 : 46,
                        color: foreground,
                      ),
                    ),
                    PositionedDirectional(
                      top: small ? 6 : 12,
                      start: 8,
                      end: 8,
                      child: Text(
                        small ? 'GR8' : code,
                        textDirection: TextDirection.ltr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textStyle,
                      ),
                    ),
                    if (label != null && !small)
                      PositionedDirectional(
                        bottom: 10,
                        start: 12,
                        end: 12,
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textStyle,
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
      ..color = color.withValues(alpha: .10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final center = Offset(size.width * .72, size.height * .45);
    for (final radius in [
      size.height * .27,
      size.height * .43,
      size.height * .59,
    ]) {
      canvas.drawCircle(center, radius, paint);
    }
    for (var i = 0; i < 4; i++) {
      final x = size.width * .15 + i * 12;
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height * .5, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_CoverLines oldDelegate) => oldDelegate.color != color;
}
