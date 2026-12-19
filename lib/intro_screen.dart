import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// true setelah animasi pembuka selesai. Logo di beranda baru tampil sesudahnya,
/// supaya tidak ada dua logo sekaligus saat animasi berjalan.
final ValueNotifier<bool> introFinished = ValueNotifier<bool>(false);

double _seg(double t, double a, double b) {
  if (t <= a) return 0.0;
  if (t >= b) return 1.0;
  return (t - a) / (b - a);
}

double _lerp(double a, double b, double x) => a + (b - a) * x;

double _c01(double v) => v < 0 ? 0.0 : (v > 1 ? 1.0 : v);

/// Menampilkan animasi pembuka di atas [child] saat aplikasi dibuka.
/// Ketuk layar untuk melewatinya.
class IntroGate extends StatefulWidget {
  final Widget child;
  const IntroGate({super.key, required this.child});

  @override
  State<IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<IntroGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    _c.addStatusListener((status) {
      if (status == AnimationStatus.completed) _finish();
    });
    _c.forward();
  }

  void _finish() {
    if (_done || !mounted) return;
    introFinished.value = true;
    setState(() => _done = true);
  }

  void _skip() {
    if (_done) return;
    _c.animateTo(
      1.0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (!_done)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _skip,
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) => _IntroFrame(t: _c.value),
              ),
            ),
          ),
      ],
    );
  }
}

class _IntroFrame extends StatelessWidget {
  final double t;
  const _IntroFrame({required this.t});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final top = media.padding.top;

    final fadeIn = Curves.easeOut.transform(_seg(t, 0.04, 0.28));
    final shim = _seg(t, 0.26, 0.56);
    final go = Curves.easeInOutCubic.transform(_seg(t, 0.62, 1.0));
    final copyA = _seg(t, 0.08, 0.28) * (1 - _seg(t, 0.58, 0.72));

    // Logo: dari tengah layar ke posisi logo di beranda (tinggi 150).
    const endH = 150.0;
    const startH = 230.0;
    final scaleIn = 0.92 + 0.08 * fadeIn;
    final h = _lerp(startH, endH, go) * scaleIn;
    final cy = _lerp(size.height / 2, top + 20 + endH / 2, go);

    // Kabut menyingkap beranda dari atas ke bawah.
    const feather = 0.28;
    final edge = go * (1 + feather) - feather;
    final s1 = _c01(edge);
    final s2 = _c01(edge + feather);

    final background = Stack(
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
        const RepaintBoundary(
          child: SizedBox.expand(
            child: CustomPaint(painter: _FrostPainter()),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 18 + media.padding.bottom,
          child: Opacity(
            opacity: _c01(copyA),
            child: const Text(
              'Copyright © The Fuyu App. All Rights Reserved.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                color: Color(0x8CBEE1F5),
                decoration: TextDecoration.none,
              ),
            ),
          ),
        ),
      ],
    );

    final masked = ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [
          Color(0x00000000),
          Color(0x00000000),
          Color(0xFF000000),
          Color(0xFF000000),
        ],
        stops: [0.0, s1, s2, 1.0],
      ).createShader(rect),
      child: background,
    );

    final logo = ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (rect) {
        if (shim <= 0 || shim >= 1) {
          return const LinearGradient(
            colors: [Color(0x00FFFFFF), Color(0x00FFFFFF)],
          ).createShader(rect);
        }
        final c = -0.3 + 1.6 * shim;
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [
            Color(0x00FFFFFF),
            Color(0xB3FFFFFF),
            Color(0x00FFFFFF),
          ],
          stops: [_c01(c - 0.15), _c01(c), _c01(c + 0.15)],
        ).createShader(rect);
      },
      child: Image.asset(
        'assets/logo.png',
        height: h,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stack) => const Text(
          'FUYU APP',
          style: TextStyle(
            color: accent,
            fontSize: 26,
            fontWeight: FontWeight.w700,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );

    return Stack(
      children: [
        Positioned.fill(child: masked),
        if (go > 0.01 && go < 0.99)
          Positioned(
            left: 0,
            right: 0,
            top: (edge + feather / 2) * size.height - 75,
            height: 150,
            child: const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x006FD0F0),
                      Color(0x61A0E1FA),
                      Color(0x006FD0F0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: size.width / 2 - 210,
          top: cy - 210,
          width: 420,
          height: 420,
          child: IgnorePointer(
            child: Opacity(
              opacity: _c01(fadeIn * 0.7 * (1 - go)),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0x616FD0F0), Color(0x006FD0F0)],
                    stops: [0.0, 0.65],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: cy - h / 2,
          height: h,
          child: Opacity(
            opacity: _c01(fadeIn),
            child: Center(child: logo),
          ),
        ),
      ],
    );
  }
}

/// Kristal es sederhana di tepi layar.
class _FrostPainter extends CustomPainter {
  const _FrostPainter();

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
      final alpha = 0.05 + rnd.nextDouble() * 0.12;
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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
