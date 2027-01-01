import 'package:flutter/material.dart';

/// ألوان واجهة المساعد حسب المظهر المختار، ورسوماتها.
class AiStyle {
  const AiStyle(
      this.background, this.glow, this.panel, this.border, this.user);

  final Color background, glow, panel, border, user;
  Color get gold => const Color(0xfff2bd66);
  Color get error => const Color(0xff7a1f1f);

  static AiStyle of(String skin) => switch (skin) {
        'brown' => const AiStyle(Color(0xff2a1204), Color(0xff6b330a),
            Color(0xff3f200c), Color(0xff8a5a28), Color(0xff9c6314)),
        'green' => const AiStyle(Color(0xff06170d), Color(0xff11482a),
            Color(0xff0c2a18), Color(0xff2f7049), Color(0xff1c6e3f)),
        _ => const AiStyle(Color(0xff06121f), Color(0xff0f3a6b),
            Color(0xff0d2440), Color(0xff2f649a), Color(0xff1a5cb8)),
      };

  BoxDecoration box(Color fill, Color line) => BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: line),
      );
}

/// مسجد صغير: قبة ومئذنتان وقاعدة، يملأ المساحة المعطاة.
void _mosque(Canvas canvas, Rect r, Paint paint) {
  double x(double f) => r.left + r.width * f;
  double y(double f) => r.top + r.height * f;
  final dome = Path()
    ..moveTo(x(.28), y(.9))
    ..lineTo(x(.28), y(.62))
    ..cubicTo(x(.24), y(.4), x(.46), y(.34), x(.5), y(.14))
    ..cubicTo(x(.54), y(.34), x(.76), y(.4), x(.72), y(.62))
    ..lineTo(x(.72), y(.9))
    ..close();
  canvas.drawPath(dome, paint);
  for (final left in [.07, .83]) {
    canvas.drawRect(
        Rect.fromLTRB(x(left), y(.38), x(left + .1), y(.9)), paint);
    canvas.drawPath(
        Path()
          ..moveTo(x(left - .02), y(.39))
          ..lineTo(x(left + .05), y(.18))
          ..lineTo(x(left + .12), y(.39))
          ..close(),
        paint);
  }
  canvas.drawRect(Rect.fromLTRB(x(0), y(.88), x(1), y(1)), paint);
  canvas.drawCircle(Offset(x(.5), y(.07)), r.height * .05, paint);
}

class MosquePainter extends CustomPainter {
  const MosquePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      _mosque(canvas, Offset.zero & size, Paint()..color = color);

  @override
  bool shouldRepaint(MosquePainter old) => old.color != color;
}

/// خلفية أسفل المحادثة: توهج وظلال مساجد وقوسان ذهبيان.
class SkylinePainter extends CustomPainter {
  const SkylinePainter(this.style);
  final AiStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final area = Offset.zero & size;
    canvas.drawRect(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [style.glow.withValues(alpha: 0), style.glow],
          ).createShader(area));

    final shadow = Paint()..color = style.background;
    _mosque(canvas, Rect.fromLTWH(w * .1, h * .52, w * .3, h * .42), shadow);
    _mosque(canvas, Rect.fromLTWH(w * .6, h * .52, w * .3, h * .42), shadow);
    _mosque(canvas, Rect.fromLTWH(w * .27, h * .26, w * .46, h * .68), shadow);

    final arc = Path()
      ..moveTo(0, h * .76)
      ..quadraticBezierTo(w / 2, h * 1.12, w, h * .76);
    final ground = Path.from(arc)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(ground, shadow);
    canvas.drawPath(
        arc,
        Paint()
          ..color = style.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
  }

  @override
  bool shouldRepaint(SkylinePainter old) => old.style.glow != style.glow;
}

/// مؤشر كتابة صغير في جانب المساعد (لا يمتد على عرض الشاشة).
class TypingBubble extends StatefulWidget {
  const TypingBubble({super.key, required this.style, required this.label});
  final AiStyle style;
  final String label;

  @override
  State<TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: style.box(style.panel, style.border),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(widget.label,
              style: const TextStyle(color: Colors.white, fontSize: 13)),
          const SizedBox(width: 10),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Opacity(
                      opacity: (_controller.value * 3).floor() == i ? 1 : .35,
                      child: Icon(Icons.circle, size: 8, color: style.gold),
                    ),
                  ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
