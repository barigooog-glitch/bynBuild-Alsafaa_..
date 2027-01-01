import 'dart:math' as math;

import 'package:flutter/material.dart';

/// رموز خطية لقائمة المواقيت، مرسومة على شبكة 24×24 وتأخذ أي لون.
enum PrayerGlyph { moon, sunrise, sun, sunset, speaker, speakerOff }

class PrayerIcon extends StatelessWidget {
  const PrayerIcon(this.glyph, {super.key, required this.color, this.size = 26});

  final PrayerGlyph glyph;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _GlyphPainter(glyph, color),
      );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color);

  final PrayerGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    void line(double x1, double y1, double x2, double y2) =>
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), pen);

    /// الأفق ونصف قرص الشمس.
    void horizon() {
      line(2.5, 20, 21.5, 20);
      canvas.drawArc(
          Rect.fromCircle(center: const Offset(12, 20), radius: 5),
          math.pi, math.pi, false, pen);
    }

    void speakerBody() {
      canvas.drawPath(
          Path()
            ..moveTo(3, 9)
            ..lineTo(7, 9)
            ..lineTo(12, 5)
            ..lineTo(12, 19)
            ..lineTo(7, 15)
            ..lineTo(3, 15)
            ..close(),
          pen);
    }

    switch (glyph) {
      case PrayerGlyph.moon:
        canvas.drawPath(
            Path()
              ..moveTo(12, 3)
              ..arcToPoint(const Offset(21, 12),
                  radius: const Radius.circular(9),
                  largeArc: true,
                  clockwise: false)
              ..arcToPoint(const Offset(12, 3),
                  radius: const Radius.circular(6.6))
              ..close(),
            pen);
      case PrayerGlyph.sun:
        canvas.drawCircle(const Offset(12, 12), 4.2, pen);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          final d = Offset(math.cos(a), math.sin(a));
          const c = Offset(12, 12);
          canvas.drawLine(c + d * 7.6, c + d * 9.8, pen);
        }
      case PrayerGlyph.sunrise:
        horizon();
        line(12, 11, 12, 4);
        line(9, 7, 12, 4);
        line(12, 4, 15, 7);
      case PrayerGlyph.sunset:
        horizon();
        line(12, 4, 12, 11);
        line(9, 8, 12, 11);
        line(12, 11, 15, 8);
      case PrayerGlyph.speaker:
        speakerBody();
        for (final r in const [4.0, 8.0]) {
          canvas.drawArc(
              Rect.fromCircle(center: const Offset(12, 12), radius: r),
              -math.pi / 4, math.pi / 2, false, pen);
        }
      case PrayerGlyph.speakerOff:
        speakerBody();
        line(16, 9, 22, 15);
        line(22, 9, 16, 15);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.color != color;
}
