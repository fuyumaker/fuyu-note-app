import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Latar biru gelap dengan kristal es di tepi layar.
/// Dipakai bersama oleh animasi pembuka dan beranda supaya serasi.
class FrostBackground extends StatelessWidget {
  /// Ketebalan kristal: 0.55 halus, 0.85 sedang, 1.2 kuat.
  final double strength;
  const FrostBackground({super.key, this.strength = 0.85});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0A1A2B), Color(0xFF0B2236)],
            ),
          ),
        ),
        RepaintBoundary(
          child: SizedBox.expand(
            child: CustomPaint(painter: FrostPainter(strength)),
          ),
        ),
      ],
    );
  }
}

class FrostPainter extends CustomPainter {
  final double strength;
  const FrostPainter(this.strength);

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(11);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 46; i++) {
      final side = rnd.nextInt(4);
      final t = rnd.nextDouble();
      double x;
      double y;
      if (side == 0) {
        x = t * size.width;
        y = rnd.nextDouble() * size.height * 0.14;
      } else if (side == 1) {
        x = t * size.width;
        y = size.height * (1 - rnd.nextDouble() * 0.16);
      } else if (side == 2) {
        x = rnd.nextDouble() * size.width * 0.18;
        y = t * size.height;
      } else {
        x = size.width * (1 - rnd.nextDouble() * 0.18);
        y = t * size.height;
      }
      final r = 14 + rnd.nextDouble() * 34;
      var alpha = (0.05 + rnd.nextDouble() * 0.12) * strength;
      if (alpha > 0.5) alpha = 0.5;
      paint
        ..color = Color.fromRGBO(150, 210, 245, alpha)
        ..strokeWidth = 0.8 + rnd.nextDouble() * 0.8;
      _crystal(canvas, Offset(x, y), r, rnd.nextDouble() * math.pi, paint);
    }
  }

  void _crystal(Canvas canvas, Offset c, double r, double rot, Paint paint) {
    for (var k = 0; k < 6; k++) {
      final a = rot + k * math.pi / 3;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c, c + dir * r, paint);
      for (final f in const [0.45, 0.75]) {
        final base = c + dir * (r * f);
        for (final s in const [-1.0, 1.0]) {
          final ba = a + s * math.pi / 5;
          canvas.drawLine(
            base,
            base + Offset(math.cos(ba), math.sin(ba)) * (r * 0.28),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant FrostPainter oldDelegate) =>
      oldDelegate.strength != strength;
}
