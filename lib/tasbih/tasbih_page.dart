import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../extras.dart';
import '../l10n.dart';
import 'tasbih_model.dart';

class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage> {
  static const _key = 'tasbih';
  SharedPreferences? _prefs;
  TasbihState _state = TasbihState();
  final _undo = <String>[];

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
    // التراجع يخص العدّ، لا إعدادات الاهتزاز والصوت.
    final vibrate = _state.vibrate, sound = _state.sound;
    _change(() => _state = TasbihState.decode(_undo.removeLast())
      ..vibrate = vibrate
      ..sound = sound);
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

  Widget _chips(Look look) {
    final all = _state.all;
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              avatar: const Icon(Icons.mosque, size: 18),
              label: Text(tr('بعد الصلاة')),
              selected: _state.sequence,
              onSelected: (_) => _switch(_state.startSequence),
            ),
          ),
          for (var i = 0; i < all.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: GestureDetector(
                onLongPress:
                    i < builtInDhikr.length ? null : () => _remove(all[i]),
                child: ChoiceChip(
                  label: Text(all[i].text),
                  selected: !_state.sequence && _state.selected == i,
                  onSelected: (_) => _switch(() => _state.select(i)),
                ),
              ),
            ),
          IconButton(
              tooltip: tr('إضافة ذكر'),
              onPressed: _add,
              icon: const Icon(Icons.add_circle, color: Look.brown)),
        ],
      ),
    );
  }

  Widget _counter(Look look) {
    final size = math.min(MediaQuery.sizeOf(context).width - 64, 280.0);
    final target = _state.target;
    return Center(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: target == 0 ? 0 : _state.progress / target,
              strokeWidth: 12,
              color: Look.brown,
              backgroundColor: look.card,
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Material(
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: Ink(
                  decoration: const BoxDecoration(gradient: Look.gradient),
                  child: InkWell(
                    onTap: _tap,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${_state.count}',
                              style: const TextStyle(
                                  fontSize: 64,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white)),
                          Text(target == 0 ? '∞' : '/ $target',
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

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
    final look = Look.of(context);
    return Scaffold(
      backgroundColor: look.background,
      appBar: AppBar(
        title: Text(tr('المسبحة الإلكترونية')),
        actions: [
          if (_prefs != null) ...[
            IconButton(
                tooltip: tr('الاهتزاز'),
                icon: Icon(_state.vibrate ? Icons.vibration : Icons.mobile_off),
                onPressed: () =>
                    _change(() => _state.vibrate = !_state.vibrate)),
            IconButton(
                tooltip: tr('صوت النقر'),
                icon: Icon(_state.sound ? Icons.volume_up : Icons.volume_off),
                onPressed: () => _change(() => _state.sound = !_state.sound)),
          ],
        ],
      ),
      body: _prefs == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                _chips(look),
                const SizedBox(height: 8),
                Text(_state.current.text,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: look.ink)),
                Text(
                    _state.sequence
                        ? (_state.sequenceDone
                            ? tr('اكتمل التسبيح')
                            : tr('المرحلة {} من 3', _state.step + 1))
                        : tr('الدورات: {}', _state.rounds),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: look.ink)),
                const SizedBox(height: 12),
                _counter(look),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton.icon(
                        onPressed: _undo.isEmpty ? null : _undoLast,
                        icon: const Icon(Icons.undo),
                        label: Text(tr('تراجع'))),
                    const SizedBox(width: 24),
                    TextButton.icon(
                        onPressed: _reset,
                        icon: const Icon(Icons.restart_alt),
                        label: Text(tr('تصفير'))),
                  ],
                ),
                const SizedBox(height: 8),
                _stats(look),
              ],
            ),
    );
  }
}
