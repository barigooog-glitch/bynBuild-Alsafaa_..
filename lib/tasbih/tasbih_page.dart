import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../extras.dart';
import '../l10n.dart';
import 'tasbih_model.dart';

const _background = Color(0xff181a1c);
const _ink = Color(0xffdedede);
const _beadColors = [
  Color(0xff4a4a4a),
  Color(0xff8b5a2b),
  Color(0xff1f7a5a),
  Color(0xffc98a1b),
  Color(0xff2f5d9b),
];

class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage>
    with SingleTickerProviderStateMixin {
  static const _key = 'tasbih';
  SharedPreferences? _prefs;
  TasbihState _state = TasbihState();
  final _undo = <String>[];

  /// حركة انتقال حبة واحدة.
  late final AnimationController _slide = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 220));

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _state = TasbihState.decode(prefs.getString(_key));
    });
  }

  void _change(VoidCallback change) {
    setState(change);
    _prefs!.setString(_key, _state.encode());
  }

  void _tap() {
    if (_prefs == null) return;
    _slide.forward(from: 0);
    _undo.add(_state.encode());
    if (_undo.length > 100) _undo.removeAt(0);
    late Tap result;
    _change(() => result = _state.tap(DateTime.now()));
    if (_state.sound) SystemSound.play(SystemSoundType.click);
    if (!_state.vibrate) return;
    switch (result) {
      case Tap.count:
        HapticFeedback.lightImpact();
      case Tap.step:
        HapticFeedback.heavyImpact();
      case Tap.complete:
        HapticFeedback.vibrate();
    }
  }

  void _undoLast() {
    if (_undo.isEmpty) return;
    // التراجع يخص العدّ، لا إعدادات الاهتزاز والصوت واللون.
    final vibrate = _state.vibrate, sound = _state.sound, bead = _state.bead;
    _change(() => _state = TasbihState.decode(_undo.removeLast())
      ..vibrate = vibrate
      ..sound = sound
      ..bead = bead);
  }

  /// يمنع التراجع بعد تغيير الذكر حتى لا يعود اختيار قديم.
  void _switch(VoidCallback change) {
    _undo.clear();
    _change(change);
  }

  Future<bool> _confirm(String title) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(tr('إلغاء'))),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(tr('تأكيد'))),
          ],
        ),
      ) ??
      false;

  Future<void> _reset() async {
    if (await _confirm(tr('تصفير العدّاد الحالي؟')) && mounted) {
      _switch(_state.reset);
    }
  }

  Future<void> _remove(Dhikr d) async {
    if (await _confirm(tr('حذف «{}»؟', d.text)) && mounted) {
      _switch(() => _state.remove(d));
    }
  }

  Future<void> _add() async {
    var text = '';
    var target = '33';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('إضافة ذكر')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              autofocus: true,
              maxLength: 120,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(labelText: tr('نص الذكر')),
              onChanged: (v) => text = v,
            ),
            TextFormField(
              initialValue: target,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: tr('الهدف (0 = بلا هدف)')),
              onChanged: (v) => target = v,
            ),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(tr('إلغاء'))),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(tr('تأكيد'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    var added = false;
    _switch(() => added = _state.add(text, int.tryParse(target) ?? 0));
    if (!added) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('الذكر فارغ أو موجود من قبل'))));
    }
  }

  /// قائمة اختيار الذكر وإضافته وحذفه.
  Future<void> _choose() async {
    final all = _state.all;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) {
        void pick(VoidCallback change) {
          Navigator.pop(c);
          _switch(change);
        }

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(c).height * 0.75),
            child: ListView(shrinkWrap: true, children: [
              ListTile(
                leading: const Icon(Icons.mosque),
                title: Text(tr('بعد الصلاة')),
                selected: _state.sequence,
                onTap: () => pick(_state.startSequence),
              ),
              for (var i = 0; i < all.length; i++)
                ListTile(
                  title: Text(all[i].text, textDirection: TextDirection.rtl),
                  subtitle: Text(
                      all[i].target == 0 ? '∞' : '${all[i].target}',
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.end),
                  selected: !_state.sequence && _state.selected == i,
                  onTap: () => pick(() => _state.select(i)),
                  trailing: i < builtInDhikr.length
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () {
                            Navigator.pop(c);
                            _remove(all[i]);
                          },
                        ),
                ),
              ListTile(
                leading: const Icon(Icons.add_circle),
                title: Text(tr('إضافة ذكر')),
                onTap: () {
                  Navigator.pop(c);
                  _add();
                },
              ),
            ]),
          ),
        );
      },
    );
  }

  Future<void> _colors() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(tr('لون الحبات')),
            const SizedBox(height: 12),
            Wrap(spacing: 16, runSpacing: 12, children: [
              for (var i = 0; i < _beadColors.length; i++)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    Navigator.pop(c);
                    _change(() => _state.bead = i);
                  },
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: _beadColors[i],
                    child: _state.bead == i
                        ? const Icon(Icons.check, color: Colors.white)
                        : null,
                  ),
                ),
            ]),
          ]),
        ),
      ),
    );
  }

  Future<void> _showStats() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: _stats(Look.of(c)),
        ),
      ),
    );
  }

  Widget _card() {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xff211f1c),
        borderRadius: BorderRadius.circular(18),
      ),
      child: CustomPaint(
        painter: const _CornerPainter(),
        child: Stack(children: [
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 24),
              child: Text(_state.current.text,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                      fontSize: 28, height: 1.8, color: _ink)),
            ),
          ),
          PositionedDirectional(
            end: 6,
            top: 0,
            bottom: 0,
            child: IconButton(
              tooltip: tr('الذكر التالي'),
              iconSize: 40,
              color: const Color(0xff8a7a55),
              icon: Icon(rtl ? Icons.arrow_left : Icons.arrow_right),
              onPressed: () => _switch(_state.next),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _counter() {
    final target = _state.target;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text.rich(
            TextSpan(
              style: const TextStyle(color: _ink),
              children: [
                TextSpan(
                    text: '${target == 0 ? _state.count : _state.progress}',
                    style: const TextStyle(fontSize: 64)),
                TextSpan(
                    text: target == 0 ? ' / ∞' : '/$target',
                    style: const TextStyle(fontSize: 34)),
              ],
            ),
            textDirection: TextDirection.ltr,
          ),
          Text(
              _state.sequenceDone
                  ? tr('اكتمل التسبيح')
                  : tr('الجولات: {}', _state.rounds),
              style: const TextStyle(fontSize: 16, color: _ink)),
        ],
      ),
    );
  }

  /// منطقة العد: ضغطة أو سحبة أفقية تحسب تسبيحة واحدة.
  Widget _counting() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      onHorizontalDragEnd: (_) => _tap(),
      child: Column(children: [
        _counter(),
        Expanded(
          child: CustomPaint(
            size: Size.infinite,
            painter: _BeadPainter(_slide, _beadColors[_state.bead % _beadColors.length]),
          ),
        ),
        Text(tr('اضغط أو اسحب للعد'),
            style: const TextStyle(color: Colors.white38)),
        const SizedBox(height: 12),
      ]),
    );
  }

  Widget _square(IconData icon, String tip, VoidCallback onPressed) =>
      IconButton(
        tooltip: tip,
        onPressed: onPressed,
        icon: Icon(icon),
        style: IconButton.styleFrom(
          fixedSize: const Size.square(56),
          foregroundColor: _ink,
          backgroundColor: const Color(0xff222528),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );

  Widget _stats(Look look) {
    final now = DateTime.now();
    final week = _state.lastDays(now);
    final top = week.fold(1, math.max);
    Widget cell(String label, int value) => Expanded(
          child: Column(children: [
            Text('$value',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: look.ink)),
            Text(tr(label), style: TextStyle(fontSize: 12, color: look.ink)),
          ]),
        );
    return Panel(
      child: Column(children: [
        Row(children: [
          cell('اليوم', week.last),
          cell('المجموع', _state.total),
          cell('أيام متتالية', _state.streak(now)),
        ]),
        const SizedBox(height: 12),
        Text(tr('آخر 7 أيام'), style: TextStyle(fontSize: 12, color: look.ink)),
        const SizedBox(height: 4),
        SizedBox(
          height: 80,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final v in week)
                Expanded(
                  child: Tooltip(
                    message: '$v',
                    child: Container(
                      height: 4 + 76 * v / top,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                          gradient: Look.gradient,
                          borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = _prefs != null;
    return Theme(
      // هذه الشاشة داكنة دائماً، مثل التصميم المطلوب.
      data: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorSchemeSeed: Look.brown,
          scaffoldBackgroundColor: _background),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: _background,
          scrolledUnderElevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('التسبيح'), style: const TextStyle(color: _ink)),
              if (ready)
                Text(
                    _state.sequence
                        ? '${_state.step + 1}/$afterPrayer'
                        : '${_state.selected + 1}/${_state.all.length}',
                    textDirection: TextDirection.ltr,
                    style:
                        const TextStyle(fontSize: 13, color: Colors.white38)),
            ],
          ),
          actions: [
            if (ready) ...[
              IconButton(
                  tooltip: tr('تصفير'),
                  icon: const Icon(Icons.refresh),
                  onPressed: _reset),
              IconButton(
                  tooltip: tr('الاهتزاز'),
                  icon: Icon(
                      _state.vibrate ? Icons.vibration : Icons.mobile_off),
                  onPressed: () =>
                      _change(() => _state.vibrate = !_state.vibrate)),
              PopupMenuButton<VoidCallback>(
                icon: const Icon(Icons.more_horiz),
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  PopupMenuItem(
                      value: _undoLast,
                      enabled: _undo.isNotEmpty,
                      child: Text(tr('تراجع'))),
                  CheckedPopupMenuItem(
                      value: () =>
                          _change(() => _state.sound = !_state.sound),
                      checked: _state.sound,
                      child: Text(tr('صوت النقر'))),
                  PopupMenuItem(
                      value: _showStats, child: Text(tr('الإحصاءات'))),
                ],
              ),
            ],
          ],
        ),
        body: !ready
            ? const Center(child: CircularProgressIndicator())
            : SafeArea(
                child: LayoutBuilder(
                  // على الشاشات القصيرة أو الوضع الأفقي يصبح المحتوى قابلاً للتمرير.
                  builder: (context, box) => SingleChildScrollView(
                    child: SizedBox(
                      height: math.max(box.maxHeight, 600),
                      child: Column(children: [
                        Expanded(flex: 4, child: _card()),
                        const SizedBox(height: 24),
                        Expanded(flex: 5, child: _counting()),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _square(Icons.edit_outlined, tr('اختيار الذكر'),
                                  _choose),
                              _square(Icons.palette_outlined, tr('لون الحبات'),
                                  _colors),
                            ],
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// سبحة على خيط منحنٍ: مجموعتان من الحبات بينهما فراغ تعبره حبة مع كل تسبيحة.
class _BeadPainter extends CustomPainter {
  _BeadPainter(this.slide, this.color) : super(repaint: slide);
  final Animation<double> slide;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final r = math.min(w * 0.065, h * 0.2);
    final path = Path()
      ..moveTo(-w * 0.15, h * 0.92)
      ..quadraticBezierTo(w * 0.42, h * 0.40, w * 1.15, h * 0.30);
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.white12);

    final line = path.computeMetrics().first;
    final step = r * 1.95;
    // موضع آخر حبة في اليسار وأول حبة في اليمين على طول الخيط.
    final left = line.length * 0.36, right = line.length * 0.69;
    final t = Curves.easeInOut.transform(slide.value);

    void bead(double at) {
      if (at < 0 || at > line.length) return;
      final center = line.getTangentForOffset(at)!.position;
      final rect = Rect.fromCircle(center: center, radius: r);
      canvas.drawCircle(
          center,
          r,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.35, -0.45),
              radius: 0.95,
              colors: [
                Color.lerp(color, Colors.white, 0.35)!,
                color,
                Color.lerp(color, Colors.black, 0.75)!,
              ],
              stops: const [0, 0.55, 1],
            ).createShader(rect));
      canvas.drawArc(
          rect.deflate(r * 0.22),
          math.pi * 1.1,
          math.pi * 0.35,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = r * 0.09
            ..color = Colors.white54);
    }

    // الحبة المنتقلة من اليمين إلى اليسار؛ أول الحركة ونهايتها متطابقتان.
    bead(right + (left - right) * t);
    for (var i = 0; i < 8; i++) {
      bead(left - (i + t) * step);
      bead(right + (i + 1 - t) * step);
    }
  }

  @override
  bool shouldRepaint(_BeadPainter old) => old.color != color;
}

/// زخرفة هندسية خفيفة في أركان بطاقة الذكر.
class _CornerPainter extends CustomPainter {
  const _CornerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x40c9a96a);
    for (final (x, y, sx, sy) in [
      (0.0, 0.0, 1.0, 1.0),
      (size.width, 0.0, -1.0, 1.0),
      (0.0, size.height, 1.0, -1.0),
      (size.width, size.height, -1.0, -1.0),
    ]) {
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(sx, sy);
      for (final radius in [20.0, 32.0]) {
        canvas.drawArc(Rect.fromCircle(center: Offset.zero, radius: radius), 0,
            math.pi / 2, false, paint);
      }
      for (var i = 0; i < 3; i++) {
        final a = math.pi / 12 + i * math.pi / 6;
        canvas.drawCircle(
            Offset(math.cos(a), math.sin(a)) * 42, 6, paint);
      }
      canvas.drawLine(const Offset(52, 8), const Offset(78, 8), paint);
      canvas.drawLine(const Offset(8, 52), const Offset(8, 78), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CornerPainter old) => false;
}
