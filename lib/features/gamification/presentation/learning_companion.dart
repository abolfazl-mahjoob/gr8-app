import 'package:flutter/material.dart';

import '../../../design_system/tokens/brand_colors.dart';

enum CompanionMood { hello, celebrate, study, rest }

/// Native vector projection of the public, owner-designated GR8 /app
/// companion. The 120-unit geometry follows the deployed reference SVG.
class LearningCompanion extends StatelessWidget {
  const LearningCompanion({
    this.mood = CompanionMood.hello,
    this.size = 98,
    super.key,
  });

  final CompanionMood mood;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _CompanionPainter(mood)),
    ),
  );
}

class _CompanionPainter extends CustomPainter {
  const _CompanionPainter(this.mood);

  final CompanionMood mood;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120, size.height / 120);
    final ink = Paint()
      ..color = BrandColors.ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint();
    void path(Path p, {Color? color, double width = 2.5}) {
      if (color != null) canvas.drawPath(p, fill..color = color);
      canvas.drawPath(p, ink..strokeWidth = width);
    }

    canvas.drawOval(
      const Rect.fromLTRB(24, 102, 98, 114),
      fill..color = BrandColors.line.withValues(alpha: .45),
    );
    path(
      Path()
        ..moveTo(60, 29)
        ..cubicTo(49, 17, 49, 9, 53, 4)
        ..relativeCubicTo(14, 2, 20, 11, 18, 23),
      color: BrandColors.accent,
    );
    path(
      Path()
        ..moveTo(64, 27)
        ..cubicTo(69, 12, 81, 9, 95, 12)
        ..relativeCubicTo(-1, 13, -14, 20, -30, 18),
      color: BrandColors.accent,
    );
    path(
      Path()
        ..moveTo(26, 76)
        ..quadraticBezierTo(10, 75, 10, 64)
        ..quadraticBezierTo(12, 58, 22, 65)
        ..moveTo(91, 76)
        ..quadraticBezierTo(108, 73, 110, 61)
        ..quadraticBezierTo(107, 54, 97, 64),
      width: 5,
    );
    path(
      Path()
        ..moveTo(44, 98)
        ..lineTo(40, 107)
        ..moveTo(78, 98)
        ..lineTo(82, 107),
      width: 6,
    );
    path(
      Path()
        ..moveTo(62, 25)
        ..cubicTo(37, 25, 22, 42, 22, 66)
        ..relativeCubicTo(0, 24, 15, 36, 38, 36)
        ..relativeCubicTo(25, 0, 39, -13, 39, -36)
        ..relativeCubicTo(0, -25, -14, -41, -37, -41)
        ..close(),
      color: BrandColors.soft,
      width: 3,
    );
    canvas.drawPath(
      Path()
        ..moveTo(34, 48)
        ..quadraticBezierTo(43, 35, 57, 35),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 6,
    );
    if (mood == CompanionMood.study) {
      for (final x in [44.0, 78.0]) {
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, 61), width: 7, height: 10),
          fill..color = BrandColors.ink,
        );
      }
    } else {
      final eye = mood == CompanionMood.rest ? 5.0 : -8.0;
      path(
        Path()
          ..moveTo(38, 62)
          ..relativeQuadraticBezierTo(6, eye, 12, 0)
          ..moveTo(72, 62)
          ..relativeQuadraticBezierTo(6, eye, 12, 0),
        width: 3.5,
      );
    }
    for (final x in [36.0, 86.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 72), width: 12, height: 6),
        fill..color = BrandColors.accent,
      );
    }
    if (mood == CompanionMood.study || mood == CompanionMood.rest) {
      path(
        Path()
          ..moveTo(54, 73)
          ..relativeQuadraticBezierTo(7, 7, 14, 0),
      );
    } else {
      path(
        Path()
          ..moveTo(52, 72)
          ..relativeQuadraticBezierTo(9, 15, 18, 0)
          ..close(),
        color: BrandColors.ink,
      );
    }
    if (mood == CompanionMood.study) {
      path(
        Path()
          ..moveTo(39, 82)
          ..relativeQuadraticBezierTo(12, -5, 22, 2)
          ..relativeQuadraticBezierTo(11, -7, 23, -2)
          ..relativeLineTo(0, 17)
          ..relativeQuadraticBezierTo(-12, -4, -23, 2)
          ..relativeQuadraticBezierTo(-10, -6, -22, -2)
          ..close(),
        color: const Color(0xFFFFF1D3),
        width: 2,
      );
      path(
        Path()
          ..moveTo(61, 84)
          ..lineTo(61, 101),
        width: 2,
      );
    }
    if (mood == CompanionMood.celebrate) {
      for (final center in [const Offset(13, 29), const Offset(105, 41)]) {
        final x = center.dx;
        final y = center.dy;
        canvas.drawPath(
          Path()
            ..moveTo(x, y - 10)
            ..lineTo(x + 3, y - 3)
            ..lineTo(x + 10, y)
            ..lineTo(x + 3, y + 3)
            ..lineTo(x, y + 10)
            ..lineTo(x - 3, y + 3)
            ..lineTo(x - 10, y)
            ..lineTo(x - 3, y - 3)
            ..close(),
          fill..color = BrandColors.accent,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CompanionPainter oldDelegate) => oldDelegate.mood != mood;
}
