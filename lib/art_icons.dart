import 'dart:math';

import 'package:flutter/material.dart';

/// تدرّجات ألوان أيقونات الواجهة.
const gLime = [Color(0xff7ee000), Color(0xff00a62e)];
const gTeal = [Color(0xff00d27a), Color(0xff00a9a5)];
const gSky = [Color(0xff00c6d8), Color(0xff0086d6)];
const gNight = [Color(0xff2f8cff), Color(0xff3a46d8)];
const gGold = [Color(0xffffd257), Color(0xffe89a12)];

/// يلوّن أي أيقونة بتدرّج من الأعلى إلى الأسفل.
class GradientIcon extends StatelessWidget {
  const GradientIcon({super.key, required this.colors, required this.child});

  final List<Color> colors;
  final Widget child;

  @override
  Widget build(BuildContext context) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (rect) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(rect),
        child: child,
      );
}

/// حبات السبحة (لا توجد في أيقونات Material).
class BeadsIcon extends StatelessWidget {
  const BeadsIcon({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _Beads());
}

class _Beads extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    final w = size.width;
    final center = Offset(w / 2, w * .40);
    for (var i = 0; i < 11; i++) {
      final angle = pi / 2 + 2 * pi * i / 11;
      canvas.drawCircle(
          center + Offset(cos(angle), sin(angle)) * (w * .32), w * .085, paint);
    }
    canvas.drawRRect(
      RRect.fromLTRBR(
          w * .43, w * .78, w * .57, w, Radius.circular(w * .06)),
      paint,
    );
  }

  @override
  bool shouldRepaint(_Beads oldDelegate) => false;
}
