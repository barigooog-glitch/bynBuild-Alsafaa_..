import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../extras.dart';

import 'islamic_events.dart';

Color get _ink => Color(Look.green ? 0xff0f4a2c : 0xff12386b);

/// شريط زجاجي يعرض المناسبات واحدة تلو الأخرى: تدخل من اليمين وتخرج يساراً.
class NewsTicker extends StatefulWidget {
  const NewsTicker({super.key, required this.now, required this.lang});

  final DateTime now;
  final String lang;

  static const height = 52.0;

  @override
  State<NewsTicker> createState() => _NewsTickerState();
}

class _NewsTickerState extends State<NewsTicker> {
  Timer? _timer;
  List<IslamicEvent> _events = const [];
  String _key = '';
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
    _restart();
  }

  @override
  void didUpdateWidget(NewsTicker old) {
    super.didUpdateWidget(old);
    _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// الحساب مرة واحدة لكل يوم ولغة، رغم أن الصفحة تُعاد كل ثانية.
  void _refresh() {
    final n = widget.now;
    final key = '${n.year}-${n.month}-${n.day}-${widget.lang}';
    if (key == _key) return;
    _key = key;
    _events = islamicEvents(n, widget.lang);
    _index %= _events.length;
  }

  void _restart() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      // لا حاجة للتحريك إذا كانت صفحة أخرى فوق الرئيسية.
      if (ModalRoute.of(context)?.isCurrent ?? true) _advance();
    });
  }

  void _advance() => setState(() => _index = (_index + 1) % _events.length);

  static IconData _icon(EventKind kind) => switch (kind) {
        EventKind.ramadan => Icons.nightlight_round,
        EventKind.whiteDays => Icons.brightness_5,
        EventKind.arafah => Icons.landscape,
        EventKind.ashura => Icons.water_drop,
        EventKind.occasion => Icons.event,
        EventKind.fasting => Icons.restaurant,
        EventKind.deed => Icons.volunteer_activism,
      };

  Widget _message(IslamicEvent e) => Row(
        key: ValueKey('$_key-$_index'),
        children: [
          Icon(_icon(e.kind), color: const Color(0xffc98a1b), size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: LayoutBuilder(
              // النص الطويل يصغر بدل أن يُقص.
              builder: (context, box) => FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: box.maxWidth,
                  child: Text(
                    e.text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: _ink,
                        fontSize: 14,
                        height: 1.3,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final current = ValueKey('$_key-$_index');
    final radius = BorderRadius.circular(NewsTicker.height / 2);
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: const [
            BoxShadow(
                color: Color(0x22000000), blurRadius: 12, offset: Offset(0, 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              height: NewsTicker.height,
              padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .78),
                borderRadius: radius,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: Row(
                  children: [
                    Expanded(
                      child: ClipRect(
                        child: AnimatedSwitcher(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 600),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) =>
                              SlideTransition(
                            // الداخلة تأتي من اليمين، والخارجة تغادر يساراً.
                            position: Tween(
                              begin: Offset(child.key == current ? 1 : -1, 0),
                              end: Offset.zero,
                            ).animate(animation),
                            child: FadeTransition(
                                opacity: animation, child: child),
                          ),
                          child: _message(_events[_index]),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                          rtl ? Icons.chevron_left : Icons.chevron_right,
                          color: _ink),
                      onPressed: () {
                        _advance();
                        _restart();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
