// Lucide v0.468.0, adapted from the upstream SVG geometry.
// See licenses/lucide.txt. No icon-font or SVG-engine dependency is needed.
import 'package:flutter/material.dart';

enum Gr8Glyph {
  user,
  monitorSmartphone,
  logOut,
  lock,
  chevronLeft,
  refreshCw,
  palette,
  menu,
  arrowRight,
  info,
  circleAlert,
  ellipsis,
  x,
}

class Gr8Icon extends StatelessWidget {
  const Gr8Icon(this.glyph, {this.size = 20, this.color, super.key});

  final Gr8Glyph glyph;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _LucidePainter(
      glyph,
      color ??
          IconTheme.of(context).color ??
          Theme.of(context).colorScheme.onSurface,
    ),
  );
}

class _LucidePainter extends CustomPainter {
  const _LucidePainter(this.glyph, this.color);

  final Gr8Glyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;
    switch (glyph) {
      case Gr8Glyph.user:
        canvas.drawPath(
          Path()
            ..moveTo(19, 21)
            ..lineTo(19, 19)
            ..arcToPoint(
              Offset(15, 15),
              radius: Radius.elliptical(4, 4),
              clockwise: false,
            )
            ..lineTo(9, 15)
            ..arcToPoint(
              Offset(5, 19),
              radius: Radius.elliptical(4, 4),
              clockwise: false,
            )
            ..lineTo(5, 21),
          paint,
        );
        canvas.drawCircle(Offset(12, 7), 4, paint);
        break;
      case Gr8Glyph.monitorSmartphone:
        canvas.drawPath(
          Path()
            ..moveTo(18, 8)
            ..lineTo(18, 6)
            ..arcToPoint(
              Offset(16, 4),
              radius: Radius.elliptical(2, 2),
              clockwise: false,
            )
            ..lineTo(4, 4)
            ..arcToPoint(
              Offset(2, 6),
              radius: Radius.elliptical(2, 2),
              clockwise: false,
            )
            ..lineTo(2, 13)
            ..arcToPoint(
              Offset(4, 15),
              radius: Radius.elliptical(2, 2),
              clockwise: false,
            )
            ..lineTo(12, 15),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(10, 19)
            ..lineTo(10, 15.04)
            ..lineTo(10, 18.19),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(7, 19)
            ..lineTo(12, 19),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(16, 12, 6, 10),
            const Radius.circular(2),
          ),
          paint,
        );
        break;
      case Gr8Glyph.logOut:
        canvas.drawPath(
          Path()
            ..moveTo(9, 21)
            ..lineTo(5, 21)
            ..arcToPoint(
              Offset(3, 19),
              radius: Radius.elliptical(2, 2),
              clockwise: true,
            )
            ..lineTo(3, 5)
            ..arcToPoint(
              Offset(5, 3),
              radius: Radius.elliptical(2, 2),
              clockwise: true,
            )
            ..lineTo(9, 3),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(16, 17)
            ..lineTo(21, 12)
            ..lineTo(16, 7),
          paint,
        );
        canvas.drawLine(Offset(21, 12), Offset(9, 12), paint);
        break;
      case Gr8Glyph.lock:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(3, 11, 18, 11),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(7, 11)
            ..lineTo(7, 7)
            ..arcToPoint(
              Offset(17, 7),
              radius: Radius.elliptical(5, 5),
              clockwise: true,
            )
            ..lineTo(17, 11),
          paint,
        );
        break;
      case Gr8Glyph.chevronLeft:
        canvas.drawPath(
          Path()
            ..moveTo(15, 18)
            ..lineTo(9, 12)
            ..lineTo(15, 6),
          paint,
        );
        break;
      case Gr8Glyph.refreshCw:
        canvas.drawPath(
          Path()
            ..moveTo(3, 12)
            ..arcToPoint(
              Offset(12, 3),
              radius: Radius.elliptical(9, 9),
              clockwise: true,
            )
            ..arcToPoint(
              Offset(18.74, 5.74),
              radius: Radius.elliptical(9.75, 9.75),
              clockwise: true,
            )
            ..lineTo(21, 8),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(21, 3)
            ..lineTo(21, 8)
            ..lineTo(16, 8),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(21, 12)
            ..arcToPoint(
              Offset(12, 21),
              radius: Radius.elliptical(9, 9),
              clockwise: true,
            )
            ..arcToPoint(
              Offset(5.26, 18.26),
              radius: Radius.elliptical(9.75, 9.75),
              clockwise: true,
            )
            ..lineTo(3, 16),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(8, 16)
            ..lineTo(3, 16)
            ..lineTo(3, 21),
          paint,
        );
        break;
      case Gr8Glyph.palette:
        canvas.drawCircle(Offset(13.5, 6.5), 0.5, fill);
        canvas.drawCircle(Offset(17.5, 10.5), 0.5, fill);
        canvas.drawCircle(Offset(8.5, 7.5), 0.5, fill);
        canvas.drawCircle(Offset(6.5, 12.5), 0.5, fill);
        canvas.drawPath(
          Path()
            ..moveTo(12, 2)
            ..cubicTo(6.5, 2, 2, 6.5, 2, 12)
            ..cubicTo(2, 17.5, 6.5, 22, 12, 22)
            ..cubicTo(12.926, 22, 13.648, 21.254, 13.648, 20.312)
            ..cubicTo(13.648, 19.875, 13.468, 19.477, 13.211, 19.187)
            ..cubicTo(12.921, 18.898, 12.773, 18.535, 12.773, 18.062)
            ..arcToPoint(
              Offset(14.441, 16.394),
              radius: Radius.elliptical(1.64, 1.64),
              clockwise: true,
            )
            ..lineTo(16.437, 16.394)
            ..cubicTo(19.488, 16.394, 21.992, 13.891, 21.992, 10.84)
            ..cubicTo(21.965, 6.012, 17.461, 2, 12, 2)
            ..close(),
          paint,
        );
        break;
      case Gr8Glyph.menu:
        canvas.drawLine(Offset(4, 12), Offset(20, 12), paint);
        canvas.drawLine(Offset(4, 6), Offset(20, 6), paint);
        canvas.drawLine(Offset(4, 18), Offset(20, 18), paint);
        break;
      case Gr8Glyph.arrowRight:
        canvas.drawPath(
          Path()
            ..moveTo(5, 12)
            ..lineTo(19, 12),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(12, 5)
            ..lineTo(19, 12)
            ..lineTo(12, 19),
          paint,
        );
        break;
      case Gr8Glyph.info:
        canvas.drawCircle(Offset(12, 12), 10, paint);
        canvas.drawPath(
          Path()
            ..moveTo(12, 16)
            ..lineTo(12, 12),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(12, 8)
            ..lineTo(12.01, 8),
          paint,
        );
        break;
      case Gr8Glyph.circleAlert:
        canvas.drawCircle(Offset(12, 12), 10, paint);
        canvas.drawLine(Offset(12, 8), Offset(12, 12), paint);
        canvas.drawLine(Offset(12, 16), Offset(12.01, 16), paint);
        break;
      case Gr8Glyph.ellipsis:
        canvas.drawCircle(Offset(12, 12), 1, paint);
        canvas.drawCircle(Offset(19, 12), 1, paint);
        canvas.drawCircle(Offset(5, 12), 1, paint);
        break;
      case Gr8Glyph.x:
        canvas.drawPath(
          Path()
            ..moveTo(18, 6)
            ..lineTo(6, 18),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(6, 6)
            ..lineTo(18, 18),
          paint,
        );
        break;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LucidePainter oldDelegate) =>
      oldDelegate.glyph != glyph || oldDelegate.color != color;
}
