// Lucide v0.468.0, adapted from the upstream SVG geometry.
// See licenses/lucide.txt. No icon-font or SVG-engine dependency is needed.
import 'package:flutter/material.dart';

enum Gr8Glyph {
  code,
  globe,
  user,
  star,
  flame,
  zap,
  gem,
  clock,
  graduationCap,
  users,
  trophy,
  bell,
  messageSquare,
  mic,
  micOff,
  video,
  videoOff,
  hand,
  house,
  search,
  compass,
  bookOpen,
  library,
  download,
  fileText,
  headphones,
  bookmark,
  highlighter,
  penLine,
  note,
  chevronRight,
  wallet,
  play,
  pause,
  rotateCcw,
  rotateCw,
  skipBack10,
  skipForward10,
  maximize,
  minimize,
  settings2,
  volume2,
  volumeX,
  check,
  smartphone,
  shieldCheck,
  arrowLeft,
  mail,
  monitorSmartphone,
  logOut,
  lock,
  chevronLeft,
  refreshCw,
  palette,
  sun,
  moon,
  menu,
  arrowRight,
  info,
  circleAlert,
  ellipsis,
  x,
}

class Gr8Icon extends StatelessWidget {
  const Gr8Icon(
    this.glyph, {
    this.size = 20,
    this.color,
    this.filled = false,
    super.key,
  });

  final Gr8Glyph glyph;
  final double size;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) => Center(
    widthFactor: 1,
    heightFactor: 1,
    child: CustomPaint(
      size: Size.square(size),
      painter: _LucidePainter(
        glyph,
        color ??
            IconTheme.of(context).color ??
            Theme.of(context).colorScheme.onSurface,
        filled,
      ),
    ),
  );
}

class _LucidePainter extends CustomPainter {
  const _LucidePainter(this.glyph, this.color, this.filled);

  final Gr8Glyph glyph;
  final Color color;
  final bool filled;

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
      case Gr8Glyph.code:
        canvas.drawPath(
          Path()
            ..moveTo(8, 6)
            ..lineTo(2, 12)
            ..lineTo(8, 18)
            ..moveTo(16, 6)
            ..lineTo(22, 12)
            ..lineTo(16, 18),
          paint,
        );
      case Gr8Glyph.globe:
        canvas.drawCircle(const Offset(12, 12), 10, paint);
        canvas.drawOval(const Rect.fromLTRB(7, 2, 17, 22), paint);
        canvas.drawLine(const Offset(2, 12), const Offset(22, 12), paint);
      case Gr8Glyph.star:
        canvas.drawPath(
          Path()
            ..moveTo(12, 2)
            ..lineTo(15, 8.5)
            ..lineTo(22, 9.5)
            ..lineTo(17, 14.5)
            ..lineTo(18, 22)
            ..lineTo(12, 18.5)
            ..lineTo(6, 22)
            ..lineTo(7, 14.5)
            ..lineTo(2, 9.5)
            ..lineTo(9, 8.5)
            ..close(),
          paint,
        );
      case Gr8Glyph.flame:
        canvas.drawPath(
          Path()
            ..moveTo(12, 3)
            ..cubicTo(12.5, 5.5, 14, 7.5, 16, 9.5)
            ..cubicTo(18, 11, 19, 13, 19, 15)
            ..cubicTo(19, 19, 16, 22, 12, 22)
            ..cubicTo(8, 22, 5, 19, 5, 15)
            ..quadraticBezierTo(5, 13, 6, 11.5)
            ..cubicTo(5, 15, 11, 16, 11, 12)
            ..cubicTo(11, 10, 7, 8, 12, 3)
            ..close(),
          paint,
        );
      case Gr8Glyph.zap:
        canvas.drawPath(
          Path()
            ..moveTo(13, 2)
            ..lineTo(3, 14)
            ..lineTo(11, 14)
            ..lineTo(10, 22)
            ..lineTo(21, 10)
            ..lineTo(13, 10)
            ..close(),
          paint,
        );
      case Gr8Glyph.gem:
        canvas.drawPath(
          Path()
            ..moveTo(6, 3)
            ..lineTo(18, 3)
            ..lineTo(22, 9)
            ..lineTo(12, 22)
            ..lineTo(2, 9)
            ..close()
            ..moveTo(2, 9)
            ..lineTo(22, 9)
            ..moveTo(11, 3)
            ..lineTo(8, 9)
            ..lineTo(12, 22)
            ..lineTo(16, 9)
            ..lineTo(13, 3),
          paint,
        );
      case Gr8Glyph.clock:
        canvas.drawCircle(const Offset(12, 12), 10, paint);
        canvas.drawPath(
          Path()
            ..moveTo(12, 6)
            ..lineTo(12, 12)
            ..lineTo(16, 14),
          paint,
        );
      case Gr8Glyph.graduationCap:
        canvas.drawPath(
          Path()
            ..moveTo(2, 10)
            ..lineTo(12, 5)
            ..lineTo(22, 10)
            ..lineTo(12, 15)
            ..close()
            ..moveTo(6, 12)
            ..lineTo(6, 16)
            ..quadraticBezierTo(12, 22, 18, 16)
            ..lineTo(18, 12)
            ..moveTo(22, 10)
            ..lineTo(22, 16),
          paint,
        );
      case Gr8Glyph.users:
        canvas.drawCircle(const Offset(9, 7), 4, paint);
        canvas.drawPath(
          Path()
            ..moveTo(2, 21)
            ..lineTo(2, 19)
            ..quadraticBezierTo(2, 15, 6, 15)
            ..lineTo(12, 15)
            ..quadraticBezierTo(16, 15, 16, 19)
            ..lineTo(16, 21)
            ..moveTo(16, 3)
            ..cubicTo(21, 4, 21, 10, 16, 11)
            ..moveTo(22, 21)
            ..lineTo(22, 19)
            ..quadraticBezierTo(22, 16, 19, 15),
          paint,
        );
      case Gr8Glyph.trophy:
        canvas.drawPath(
          Path()
            ..moveTo(8, 21)
            ..lineTo(16, 21)
            ..moveTo(12, 17)
            ..lineTo(12, 21)
            ..moveTo(7, 4)
            ..lineTo(17, 4)
            ..lineTo(17, 10)
            ..quadraticBezierTo(17, 16, 12, 17)
            ..quadraticBezierTo(7, 16, 7, 10)
            ..close()
            ..moveTo(7, 6)
            ..lineTo(3, 6)
            ..lineTo(3, 9)
            ..quadraticBezierTo(3, 12, 7, 12)
            ..moveTo(17, 6)
            ..lineTo(21, 6)
            ..lineTo(21, 9)
            ..quadraticBezierTo(21, 12, 17, 12),
          paint,
        );
      case Gr8Glyph.bell:
        canvas.drawPath(
          Path()
            ..moveTo(18, 8)
            ..quadraticBezierTo(18, 2, 12, 2)
            ..quadraticBezierTo(6, 2, 6, 8)
            ..quadraticBezierTo(6, 14, 3, 17)
            ..lineTo(21, 17)
            ..quadraticBezierTo(18, 14, 18, 8)
            ..moveTo(10, 21)
            ..quadraticBezierTo(12, 23, 14, 21),
          paint,
        );
      case Gr8Glyph.messageSquare:
        canvas.drawPath(
          Path()
            ..moveTo(21, 15)
            ..quadraticBezierTo(21, 17, 19, 17)
            ..lineTo(8, 17)
            ..lineTo(3, 21)
            ..lineTo(3, 5)
            ..quadraticBezierTo(3, 3, 5, 3)
            ..lineTo(19, 3)
            ..quadraticBezierTo(21, 3, 21, 5)
            ..close(),
          paint,
        );
      case Gr8Glyph.mic:
      case Gr8Glyph.micOff:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(9, 2, 6, 12),
            const Radius.circular(3),
          ),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(5, 10)
            ..lineTo(5, 12)
            ..arcTo(
              const Rect.fromLTWH(5, 5, 14, 14),
              3.14159265,
              -3.14159265,
              false,
            )
            ..lineTo(19, 10),
          paint,
        );
        canvas.drawLine(const Offset(12, 19), const Offset(12, 22), paint);
        if (glyph == Gr8Glyph.micOff) {
          canvas.drawLine(const Offset(2, 2), const Offset(22, 22), paint);
        }
      case Gr8Glyph.video:
      case Gr8Glyph.videoOff:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(2, 5, 14, 14),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(16, 10)
            ..lineTo(22, 6)
            ..lineTo(22, 18)
            ..lineTo(16, 14),
          paint,
        );
        if (glyph == Gr8Glyph.videoOff) {
          canvas.drawLine(const Offset(2, 2), const Offset(22, 22), paint);
        }
      case Gr8Glyph.hand:
        canvas.drawPath(
          Path()
            ..moveTo(18, 11)
            ..lineTo(18, 7)
            ..quadraticBezierTo(18, 4, 16, 4)
            ..quadraticBezierTo(14, 4, 14, 7)
            ..lineTo(14, 10)
            ..lineTo(14, 4)
            ..quadraticBezierTo(14, 2, 12, 2)
            ..quadraticBezierTo(10, 2, 10, 4)
            ..lineTo(10, 10)
            ..lineTo(10, 5)
            ..quadraticBezierTo(8, 2, 7, 5)
            ..lineTo(7, 13)
            ..lineTo(5, 11)
            ..quadraticBezierTo(2, 10, 3, 14)
            ..lineTo(7, 20)
            ..quadraticBezierTo(9, 22, 13, 22)
            ..quadraticBezierTo(20, 22, 20, 15)
            ..lineTo(20, 10)
            ..quadraticBezierTo(19, 8, 18, 11),
          paint,
        );
      case Gr8Glyph.fileText:
        canvas.drawPath(
          Path()
            ..moveTo(14, 2)
            ..lineTo(6, 2)
            ..quadraticBezierTo(4, 2, 4, 4)
            ..lineTo(4, 20)
            ..quadraticBezierTo(4, 22, 6, 22)
            ..lineTo(18, 22)
            ..quadraticBezierTo(20, 22, 20, 20)
            ..lineTo(20, 8)
            ..close(),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(14, 2)
            ..lineTo(14, 8)
            ..lineTo(20, 8),
          paint,
        );
        canvas.drawLine(const Offset(8, 12), const Offset(16, 12), paint);
        canvas.drawLine(const Offset(8, 16), const Offset(16, 16), paint);
      case Gr8Glyph.headphones:
        canvas.drawPath(
          Path()
            ..moveTo(3, 14)
            ..lineTo(3, 12)
            ..arcTo(
              const Rect.fromLTWH(3, 3, 18, 18),
              3.14159265,
              3.14159265,
              false,
            )
            ..lineTo(21, 14),
          paint,
        );
        for (final x in [3.0, 17.0]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x, 12, 4, 8),
              const Radius.circular(2),
            ),
            paint,
          );
        }
      case Gr8Glyph.bookmark:
        canvas.drawPath(
          Path()
            ..moveTo(6, 4)
            ..quadraticBezierTo(6, 3, 8, 3)
            ..lineTo(16, 3)
            ..quadraticBezierTo(18, 3, 18, 4)
            ..lineTo(18, 21)
            ..lineTo(12, 17)
            ..lineTo(6, 21)
            ..close(),
          paint,
        );
      case Gr8Glyph.highlighter:
        canvas.drawPath(
          Path()
            ..moveTo(4, 13)
            ..lineTo(15, 2)
            ..lineTo(22, 9)
            ..lineTo(11, 20)
            ..lineTo(4, 13)
            ..close(),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(5, 14)
            ..lineTo(2, 19)
            ..lineTo(5, 22)
            ..lineTo(10, 19),
          paint,
        );
      case Gr8Glyph.penLine:
        canvas.drawPath(
          Path()
            ..moveTo(4, 16)
            ..lineTo(17, 3)
            ..lineTo(21, 7)
            ..lineTo(8, 20)
            ..lineTo(3, 21)
            ..close(),
          paint,
        );
        canvas.drawLine(const Offset(15, 5), const Offset(19, 9), paint);
        canvas.drawLine(const Offset(12, 21), const Offset(22, 21), paint);
      case Gr8Glyph.note:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 3, 18, 15),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(7, 18)
            ..lineTo(7, 22)
            ..lineTo(12, 18),
          paint,
        );
        canvas.drawLine(const Offset(7, 8), const Offset(17, 8), paint);
        canvas.drawLine(const Offset(7, 12), const Offset(14, 12), paint);
      case Gr8Glyph.chevronRight:
        canvas.drawPath(
          Path()
            ..moveTo(9, 6)
            ..lineTo(15, 12)
            ..lineTo(9, 18),
          paint,
        );
      case Gr8Glyph.download:
        canvas.drawPath(
          Path()
            ..moveTo(21, 15)
            ..lineTo(21, 19)
            ..quadraticBezierTo(21, 21, 19, 21)
            ..lineTo(5, 21)
            ..quadraticBezierTo(3, 21, 3, 19)
            ..lineTo(3, 15),
          paint,
        );
        canvas.drawLine(const Offset(12, 3), const Offset(12, 15), paint);
        canvas.drawPath(
          Path()
            ..moveTo(7, 10)
            ..lineTo(12, 15)
            ..lineTo(17, 10),
          paint,
        );
      case Gr8Glyph.library:
        canvas.drawLine(const Offset(16, 6), const Offset(20, 20), paint);
        canvas.drawLine(const Offset(12, 6), const Offset(12, 20), paint);
        canvas.drawLine(const Offset(8, 8), const Offset(8, 20), paint);
        canvas.drawLine(const Offset(4, 4), const Offset(4, 20), paint);
      case Gr8Glyph.play:
        canvas.drawPath(
          Path()
            ..moveTo(6, 3)
            ..lineTo(20, 12)
            ..lineTo(6, 21)
            ..close(),
          filled ? fill : paint,
        );
      case Gr8Glyph.pause:
        for (final x in [6.0, 14.0]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x, 4, 4, 16),
              const Radius.circular(1),
            ),
            filled ? fill : paint,
          );
        }
      case Gr8Glyph.rotateCcw:
      case Gr8Glyph.rotateCw:
      case Gr8Glyph.skipBack10:
      case Gr8Glyph.skipForward10:
        final reverse =
            glyph == Gr8Glyph.rotateCcw || glyph == Gr8Glyph.skipBack10;
        canvas.save();
        if (reverse) {
          canvas.translate(24, 0);
          canvas.scale(-1, 1);
        }
        canvas.drawPath(
          Path()
            ..moveTo(21, 12)
            ..arcTo(const Rect.fromLTWH(3, 3, 18, 18), 0, 4.71238898, false)
            ..cubicTo(14.52, 3, 16.93, 4, 18.74, 5.74)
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
        canvas.restore();
        if (glyph == Gr8Glyph.skipBack10 || glyph == Gr8Glyph.skipForward10) {
          final digits = Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.35
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round;
          canvas.drawPath(
            Path()
              ..moveTo(8, 11)
              ..lineTo(9.5, 10)
              ..lineTo(9.5, 16),
            digits,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(12, 10, 4.2, 6),
              const Radius.circular(1.7),
            ),
            digits,
          );
        }
      case Gr8Glyph.maximize:
        canvas.drawPath(
          Path()
            ..moveTo(8, 3)
            ..lineTo(5, 3)
            ..quadraticBezierTo(3, 3, 3, 5)
            ..lineTo(3, 8),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(16, 3)
            ..lineTo(19, 3)
            ..quadraticBezierTo(21, 3, 21, 5)
            ..lineTo(21, 8),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(21, 16)
            ..lineTo(21, 19)
            ..quadraticBezierTo(21, 21, 19, 21)
            ..lineTo(16, 21),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(8, 21)
            ..lineTo(5, 21)
            ..quadraticBezierTo(3, 21, 3, 19)
            ..lineTo(3, 16),
          paint,
        );
      case Gr8Glyph.minimize:
        canvas.drawPath(
          Path()
            ..moveTo(3, 8)
            ..lineTo(8, 8)
            ..lineTo(8, 3)
            ..moveTo(16, 3)
            ..lineTo(16, 8)
            ..lineTo(21, 8)
            ..moveTo(21, 16)
            ..lineTo(16, 16)
            ..lineTo(16, 21)
            ..moveTo(8, 21)
            ..lineTo(8, 16)
            ..lineTo(3, 16),
          paint,
        );
      case Gr8Glyph.settings2:
        canvas.drawLine(const Offset(20, 7), const Offset(11, 7), paint);
        canvas.drawLine(const Offset(14, 17), const Offset(5, 17), paint);
        canvas.drawCircle(const Offset(17, 17), 3, paint);
        canvas.drawCircle(const Offset(7, 7), 3, paint);
      case Gr8Glyph.volume2:
      case Gr8Glyph.volumeX:
        canvas.drawPath(
          Path()
            ..moveTo(11, 5)
            ..lineTo(6, 9)
            ..lineTo(3, 9)
            ..lineTo(3, 15)
            ..lineTo(6, 15)
            ..lineTo(11, 19)
            ..close(),
          paint,
        );
        if (glyph == Gr8Glyph.volumeX) {
          canvas.drawLine(const Offset(16, 9), const Offset(22, 15), paint);
          canvas.drawLine(const Offset(22, 9), const Offset(16, 15), paint);
        } else {
          canvas.drawPath(
            Path()
              ..moveTo(15.5, 8.5)
              ..quadraticBezierTo(19, 12, 15.5, 15.5),
            paint,
          );
          canvas.drawPath(
            Path()
              ..moveTo(19, 5)
              ..quadraticBezierTo(26, 12, 19, 19),
            paint,
          );
        }
      case Gr8Glyph.check:
        canvas.drawPath(
          Path()
            ..moveTo(20, 6)
            ..lineTo(9, 17)
            ..lineTo(4, 12),
          paint,
        );
      case Gr8Glyph.wallet:
        canvas.drawPath(
          Path()
            ..moveTo(19, 7)
            ..lineTo(19, 4)
            ..arcToPoint(
              const Offset(18, 3),
              radius: const Radius.circular(1),
              clockwise: false,
            )
            ..lineTo(5, 3)
            ..arcToPoint(
              const Offset(5, 7),
              radius: const Radius.circular(2),
              clockwise: false,
            )
            ..lineTo(20, 7)
            ..arcToPoint(const Offset(21, 8), radius: const Radius.circular(1))
            ..lineTo(21, 12)
            ..lineTo(18, 12)
            ..arcToPoint(
              const Offset(18, 16),
              radius: const Radius.circular(2),
              clockwise: false,
            )
            ..lineTo(21, 16)
            ..lineTo(21, 20)
            ..arcToPoint(const Offset(20, 21), radius: const Radius.circular(1))
            ..lineTo(5, 21)
            ..arcToPoint(const Offset(3, 19), radius: const Radius.circular(2))
            ..lineTo(3, 5),
          paint,
        );
      case Gr8Glyph.house:
        canvas.drawPath(
          Path()
            ..moveTo(15, 21)
            ..lineTo(15, 13)
            ..arcToPoint(
              const Offset(14, 12),
              radius: const Radius.circular(1),
              clockwise: false,
            )
            ..lineTo(10, 12)
            ..arcToPoint(
              const Offset(9, 13),
              radius: const Radius.circular(1),
              clockwise: false,
            )
            ..lineTo(9, 21),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(3, 10)
            ..arcToPoint(
              const Offset(3.709, 8.472),
              radius: const Radius.circular(2),
            )
            ..lineTo(10.709, 2.473)
            ..arcToPoint(
              const Offset(13.291, 2.473),
              radius: const Radius.circular(2),
            )
            ..lineTo(20.291, 8.472)
            ..arcToPoint(const Offset(21, 10), radius: const Radius.circular(2))
            ..lineTo(21, 19)
            ..arcToPoint(const Offset(19, 21), radius: const Radius.circular(2))
            ..lineTo(5, 21)
            ..arcToPoint(const Offset(3, 19), radius: const Radius.circular(2))
            ..close(),
          paint,
        );
      case Gr8Glyph.search:
        canvas.drawCircle(const Offset(11, 11), 8, paint);
        canvas.drawLine(const Offset(21, 21), const Offset(16.7, 16.7), paint);
      case Gr8Glyph.compass:
        canvas.drawPath(
          Path()
            ..moveTo(16.24, 7.76)
            ..lineTo(14.436, 13.171)
            ..arcToPoint(
              const Offset(13.171, 14.436),
              radius: const Radius.circular(2),
            )
            ..lineTo(7.76, 16.24)
            ..lineTo(9.564, 10.829)
            ..arcToPoint(
              const Offset(10.829, 9.564),
              radius: const Radius.circular(2),
            )
            ..close(),
          paint,
        );
        canvas.drawCircle(const Offset(12, 12), 10, paint);
      case Gr8Glyph.bookOpen:
        canvas.drawLine(const Offset(12, 7), const Offset(12, 21), paint);
        canvas.drawPath(
          Path()
            ..moveTo(3, 18)
            ..arcToPoint(const Offset(2, 17), radius: const Radius.circular(1))
            ..lineTo(2, 4)
            ..arcToPoint(const Offset(3, 3), radius: const Radius.circular(1))
            ..lineTo(8, 3)
            ..arcToPoint(const Offset(12, 7), radius: const Radius.circular(4))
            ..arcToPoint(
              const Offset(16, 3),
              radius: const Radius.circular(4),
              clockwise: false,
            )
            ..lineTo(21, 3)
            ..arcToPoint(const Offset(22, 4), radius: const Radius.circular(1))
            ..lineTo(22, 17)
            ..arcToPoint(const Offset(21, 18), radius: const Radius.circular(1))
            ..lineTo(15, 18)
            ..arcToPoint(
              const Offset(12, 21),
              radius: const Radius.circular(3),
              clockwise: false,
            )
            ..arcToPoint(
              const Offset(9, 18),
              radius: const Radius.circular(3),
              clockwise: false,
            )
            ..close(),
          paint,
        );
      case Gr8Glyph.sun:
        canvas.drawCircle(const Offset(12, 12), 4, paint);
        canvas.drawLine(const Offset(12, 2), const Offset(12, 4), paint);
        canvas.drawLine(const Offset(12, 20), const Offset(12, 22), paint);
        canvas.drawLine(
          const Offset(4.93, 4.93),
          const Offset(6.34, 6.34),
          paint,
        );
        canvas.drawLine(
          const Offset(17.66, 17.66),
          const Offset(19.07, 19.07),
          paint,
        );
        canvas.drawLine(const Offset(2, 12), const Offset(4, 12), paint);
        canvas.drawLine(const Offset(20, 12), const Offset(22, 12), paint);
        canvas.drawLine(
          const Offset(6.34, 17.66),
          const Offset(4.93, 19.07),
          paint,
        );
        canvas.drawLine(
          const Offset(19.07, 4.93),
          const Offset(17.66, 6.34),
          paint,
        );
      case Gr8Glyph.moon:
        canvas.drawPath(
          Path()
            ..moveTo(12, 3)
            ..arcToPoint(
              const Offset(21, 12),
              radius: const Radius.circular(6),
              clockwise: false,
            )
            ..arcToPoint(
              const Offset(12, 3),
              radius: const Radius.circular(9),
              largeArc: true,
            )
            ..close(),
          paint,
        );
      case Gr8Glyph.smartphone:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(5, 2, 14, 20),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.drawLine(const Offset(12, 18), const Offset(12.01, 18), paint);
      case Gr8Glyph.shieldCheck:
        canvas.drawPath(
          Path()
            ..moveTo(20, 13)
            ..cubicTo(20, 18, 16.5, 20.5, 12.34, 21.95)
            ..arcToPoint(
              const Offset(11.67, 21.94),
              radius: const Radius.circular(1),
              clockwise: true,
            )
            ..cubicTo(7.5, 20.5, 4, 18, 4, 13)
            ..lineTo(4, 6)
            ..arcToPoint(const Offset(5, 5), radius: const Radius.circular(1))
            ..cubicTo(7, 5, 9.5, 3.8, 11.24, 2.28)
            ..arcToPoint(
              const Offset(12.76, 2.28),
              radius: const Radius.circular(1.17),
              clockwise: true,
            )
            ..cubicTo(14.51, 3.81, 17, 5, 19, 5)
            ..arcToPoint(
              const Offset(20, 6),
              radius: const Radius.circular(1),
              clockwise: true,
            )
            ..close(),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(9, 12)
            ..lineTo(11, 14)
            ..lineTo(15, 10),
          paint,
        );
      case Gr8Glyph.arrowLeft:
        canvas.drawPath(
          Path()
            ..moveTo(12, 19)
            ..lineTo(5, 12)
            ..lineTo(12, 5),
          paint,
        );
        canvas.drawLine(const Offset(19, 12), const Offset(5, 12), paint);
      case Gr8Glyph.mail:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(2, 4, 20, 16),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(22, 7)
            ..lineTo(13.03, 12.7)
            ..arcToPoint(
              const Offset(10.97, 12.7),
              radius: const Radius.circular(1.94),
              clockwise: true,
            )
            ..lineTo(2, 7),
          paint,
        );
      case Gr8Glyph.user:
        canvas.drawPath(
          Path()
            ..moveTo(19, 21)
            ..lineTo(19, 19)
            ..arcToPoint(
              const Offset(15, 15),
              radius: const Radius.elliptical(4, 4),
              clockwise: false,
            )
            ..lineTo(9, 15)
            ..arcToPoint(
              const Offset(5, 19),
              radius: const Radius.elliptical(4, 4),
              clockwise: false,
            )
            ..lineTo(5, 21),
          paint,
        );
        canvas.drawCircle(const Offset(12, 7), 4, paint);
      case Gr8Glyph.monitorSmartphone:
        canvas.drawPath(
          Path()
            ..moveTo(18, 8)
            ..lineTo(18, 6)
            ..arcToPoint(
              const Offset(16, 4),
              radius: const Radius.elliptical(2, 2),
              clockwise: false,
            )
            ..lineTo(4, 4)
            ..arcToPoint(
              const Offset(2, 6),
              radius: const Radius.elliptical(2, 2),
              clockwise: false,
            )
            ..lineTo(2, 13)
            ..arcToPoint(
              const Offset(4, 15),
              radius: const Radius.elliptical(2, 2),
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
            const Rect.fromLTWH(16, 12, 6, 10),
            const Radius.circular(2),
          ),
          paint,
        );
      case Gr8Glyph.logOut:
        canvas.drawPath(
          Path()
            ..moveTo(9, 21)
            ..lineTo(5, 21)
            ..arcToPoint(
              const Offset(3, 19),
              radius: const Radius.elliptical(2, 2),
              clockwise: true,
            )
            ..lineTo(3, 5)
            ..arcToPoint(
              const Offset(5, 3),
              radius: const Radius.elliptical(2, 2),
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
        canvas.drawLine(const Offset(21, 12), const Offset(9, 12), paint);
      case Gr8Glyph.lock:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 11, 18, 11),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(7, 11)
            ..lineTo(7, 7)
            ..arcToPoint(
              const Offset(17, 7),
              radius: const Radius.elliptical(5, 5),
              clockwise: true,
            )
            ..lineTo(17, 11),
          paint,
        );
      case Gr8Glyph.chevronLeft:
        canvas.drawPath(
          Path()
            ..moveTo(15, 18)
            ..lineTo(9, 12)
            ..lineTo(15, 6),
          paint,
        );
      case Gr8Glyph.refreshCw:
        canvas.drawPath(
          Path()
            ..moveTo(3, 12)
            ..arcToPoint(
              const Offset(12, 3),
              radius: const Radius.elliptical(9, 9),
              clockwise: true,
            )
            ..arcToPoint(
              const Offset(18.74, 5.74),
              radius: const Radius.elliptical(9.75, 9.75),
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
              const Offset(12, 21),
              radius: const Radius.elliptical(9, 9),
              clockwise: true,
            )
            ..arcToPoint(
              const Offset(5.26, 18.26),
              radius: const Radius.elliptical(9.75, 9.75),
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
      case Gr8Glyph.palette:
        canvas.drawCircle(const Offset(13.5, 6.5), 0.5, fill);
        canvas.drawCircle(const Offset(17.5, 10.5), 0.5, fill);
        canvas.drawCircle(const Offset(8.5, 7.5), 0.5, fill);
        canvas.drawCircle(const Offset(6.5, 12.5), 0.5, fill);
        canvas.drawPath(
          Path()
            ..moveTo(12, 2)
            ..cubicTo(6.5, 2, 2, 6.5, 2, 12)
            ..cubicTo(2, 17.5, 6.5, 22, 12, 22)
            ..cubicTo(12.926, 22, 13.648, 21.254, 13.648, 20.312)
            ..cubicTo(13.648, 19.875, 13.468, 19.477, 13.211, 19.187)
            ..cubicTo(12.921, 18.898, 12.773, 18.535, 12.773, 18.062)
            ..arcToPoint(
              const Offset(14.441, 16.394),
              radius: const Radius.elliptical(1.64, 1.64),
              clockwise: true,
            )
            ..lineTo(16.437, 16.394)
            ..cubicTo(19.488, 16.394, 21.992, 13.891, 21.992, 10.84)
            ..cubicTo(21.965, 6.012, 17.461, 2, 12, 2)
            ..close(),
          paint,
        );
      case Gr8Glyph.menu:
        canvas.drawLine(const Offset(4, 12), const Offset(20, 12), paint);
        canvas.drawLine(const Offset(4, 6), const Offset(20, 6), paint);
        canvas.drawLine(const Offset(4, 18), const Offset(20, 18), paint);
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
      case Gr8Glyph.info:
        canvas.drawCircle(const Offset(12, 12), 10, paint);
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
      case Gr8Glyph.circleAlert:
        canvas.drawCircle(const Offset(12, 12), 10, paint);
        canvas.drawLine(const Offset(12, 8), const Offset(12, 12), paint);
        canvas.drawLine(const Offset(12, 16), const Offset(12.01, 16), paint);
      case Gr8Glyph.ellipsis:
        canvas.drawCircle(const Offset(12, 12), 1, paint);
        canvas.drawCircle(const Offset(19, 12), 1, paint);
        canvas.drawCircle(const Offset(5, 12), 1, paint);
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
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LucidePainter oldDelegate) =>
      oldDelegate.glyph != glyph ||
      oldDelegate.color != color ||
      oldDelegate.filled != filled;
}
