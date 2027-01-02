import 'dart:math' as math;

import 'package:flutter/material.dart';

/// أيقونة المساعد المتحركة: تطفو وتميل قليلاً وترمش.
class AiRobot extends StatefulWidget {
  const AiRobot({super.key, this.size = 46});
  final double size;

  @override
  State<AiRobot> createState() => _AiRobotState();
}

class _AiRobotState extends State<AiRobot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
      vsync: this, duration: const Duration(seconds: 4));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // تتوقف الحركة إذا عطّلها المستخدم من إعدادات الهاتف.
    if (MediaQuery.of(context).disableAnimations) {
      _motion.value = 0;
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  /// 1 عين مفتوحة، وقرب 0.1 مغمضة. رمشتان متتاليتان في كل دورة.
  double _open(double t) {
    for (final start in const [.70, .78]) {
      final p = (t - start) / .05;
      if (p > 0 && p < 1) return 1 - .9 * math.sin(p * math.pi);
    }
    return 1;
  }

  Widget _layer(String name) => Image.asset('assets/assistant/$name.png',
      width: widget.size, height: widget.size);

  @override
  Widget build(BuildContext context) {
    final body = _layer('robot_body');
    final eyes = _layer('robot_eyes');
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _motion,
        builder: (context, _) {
          final wave = math.sin(_motion.value * 2 * math.pi);
          return Transform.translate(
            offset: Offset(0, wave * widget.size * .04),
            child: Transform.rotate(
              angle: wave * .04,
              child: Stack(
                children: [
                  body,
                  Transform.scale(
                    scaleY: _open(_motion.value),
                    alignment: const Alignment(0, .09),
                    child: eyes,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
