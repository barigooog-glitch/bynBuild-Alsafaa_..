import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../extras.dart';
import '../l10n.dart';
import 'worship_model.dart';

/// أيقونة كل عبادة؛ الصلوات الخمس تشترك في صورة المسجد.
const _icons = {
  'ورد القرآن': 'quran',
  'أذكار الصباح': 'morning',
  'أذكار المساء': 'evening',
  'الوتر': 'witr',
  'الصيام': 'fasting',
  'الصدقة': 'charity',
};

class WorshipPage extends StatefulWidget {
  const WorshipPage({super.key});

  @override
  State<WorshipPage> createState() => _WorshipPageState();
}

class _WorshipPageState extends State<WorshipPage> {
  static const _key = 'worship_log';
  SharedPreferences? prefs;
  WorshipLog log = WorshipLog();

  /// 0 اليوم، 1 أمس، وهكذا.
  int ago = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      prefs = p;
      log = WorshipLog.decode(p.getString(_key));
    });
  }

  DateTime _day(int back) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - back);
  }

  String _label(DateTime d) => '${d.day}/${d.month}';

  /// لون الواجهة المختارة.
  Color get _blue => Look.brown;

  BoxDecoration _box(Look look, double radius) => BoxDecoration(
        color: look.card.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
            color: Colors.white.withValues(alpha: look.dark ? .08 : .9),
            width: 1.5),
        boxShadow: [
          BoxShadow(
              color: _blue.withValues(alpha: look.dark ? .10 : .16),
              blurRadius: 14,
              offset: const Offset(0, 4)),
        ],
      );

  Widget _square(Look look, String tip, IconData icon, VoidCallback onTap) =>
      DecoratedBox(
        decoration: _box(look, 16),
        child: IconButton(
          tooltip: tip,
          color: look.ink,
          iconSize: 28,
          icon: Icon(icon),
          onPressed: onTap,
        ),
      );

  Widget _header(Look look) => Stack(children: [
        PositionedDirectional(
          end: 40,
          bottom: 0,
          child: ExcludeSemantics(
            child: Opacity(
              opacity: look.dark ? .35 : .8,
              child: Image.asset('${Look.folder('worship')}/header.png',
                  height: 110),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _square(look, MaterialLocalizations.of(context).backButtonTooltip,
                Icons.arrow_back, () => Navigator.maybePop(context)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(tr('متابعة العبادات'),
                          style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: look.ink)),
                    ),
                    Text(tr('خطوتك نحو حياة إيمانية أفضل'),
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: _blue)),
                    const SizedBox(height: 8),
                    const SizedBox(
                      width: 170,
                      child: Row(children: [
                        Expanded(child: Divider(color: Color(0xffd49a2a))),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(Icons.diamond,
                              size: 12, color: Color(0xffd49a2a)),
                        ),
                        Expanded(child: Divider(color: Color(0xffd49a2a))),
                      ]),
                    ),
                  ]),
            ),
            const SizedBox(width: 8),
            _square(look, tr('الإحصائيات'), Icons.bar_chart, _stats),
          ]),
        ),
      ]);

  Widget _item(Look look, String item, DateTime day) {
    final done = log.done(day, item);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DecoratedBox(
        decoration: _box(look, 30),
        child: Material(
          color: Colors.transparent,
          child: CheckboxListTile(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30)),
            contentPadding:
                const EdgeInsetsDirectional.only(start: 8, end: 16),
            secondary: CircleAvatar(
              radius: 24,
              backgroundColor:
                  Color(Look.green ? 0xffe3f6ea : 0xffe3effd),
              child: Image.asset(
                  '${Look.folder('worship')}/${_icons[item] ?? 'prayer'}.png',
                  width: 36,
                  height: 36),
            ),
            title: Text(tr(item),
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: look.ink)),
            activeColor: _blue,
            side: BorderSide(color: _blue, width: 2.5),
            checkboxShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6)),
            value: done,
            onChanged: (_) {
              setState(() => log.toggle(day, item));
              prefs!.setString(_key, log.encode());
            },
          ),
        ),
      ),
    );
  }

  /// صف يوم: التاريخ وحالته، والضغط عليه يعرض ذلك اليوم للتعديل.
  Widget _dayRow(Look look, int back, VoidCallback onTap) {
    final count = log.count(_day(back));
    final full = count >= worships.length;
    const green = Color(0xff0a9f4a);
    return Material(
      color: back == ago ? _blue.withValues(alpha: .12) : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: ListTile(
        dense: true,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onTap: onTap,
        leading: Container(
          width: 76,
          padding: const EdgeInsets.symmetric(vertical: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: (full ? green : _blue).withValues(alpha: .16),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(full ? tr('مكتمل') : '$count / ${worships.length}',
              style: TextStyle(fontWeight: FontWeight.w700, color: look.ink)),
        ),
        title: Text(_label(_day(back)),
            style: TextStyle(fontWeight: FontWeight.w700, color: look.ink)),
        trailing: Icon(
            full ? Icons.check_circle : Icons.radio_button_unchecked,
            color: full ? green : _blue.withValues(alpha: .5)),
      ),
    );
  }

  /// عدد الأيام المكتملة المتتالية؛ يوم غير مكتمل بعد لا يقطع السلسلة.
  int get _streak {
    var back = log.count(_day(0)) >= worships.length ? 0 : 1;
    var n = 0;
    while (log.count(_day(back++)) >= worships.length) {
      n++;
    }
    return n;
  }

  /// الإحصائيات وآخر 30 يوماً، ويمكن اختيار أي يوم منها.
  void _stats() {
    if (prefs == null) return;
    final look = Look.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: look.background,
      builder: (sheet) => SafeArea(
        child: ListView(padding: const EdgeInsets.all(12), children: [
          ListTile(
            leading: Icon(Icons.local_fire_department, color: _blue),
            title: Text(tr('أيام متتالية'), style: TextStyle(color: look.ink)),
            trailing: Text('$_streak',
                style: TextStyle(fontSize: 22, color: look.ink)),
          ),
          for (var i = 0; i < 30; i++)
            _dayRow(look, i, () {
              Navigator.pop(sheet);
              setState(() => ago = i);
            }),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final day = _day(ago);
    return Scaffold(
      backgroundColor: look.background,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [
              _blue.withValues(alpha: look.dark ? .25 : .42),
              look.background,
            ],
          ),
        ),
        child: SafeArea(
          child: prefs == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.only(bottom: 16), children: [
                  _header(look),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(children: [
                      if (ago > 0)
                        TextButton.icon(
                          onPressed: () => setState(() => ago = 0),
                          icon: const Icon(Icons.today),
                          label: Text('${_label(day)} • ${tr('اليوم')}'),
                        ),
                      for (final item in worships) _item(look, item, day),
                      const SizedBox(height: 8),
                      DecoratedBox(
                        decoration: _box(look, 28),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(children: [
                            Row(children: [
                              Icon(Icons.calendar_month, color: look.ink),
                              const SizedBox(width: 8),
                              Text(tr('آخر 7 أيام'),
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: look.ink)),
                            ]),
                            const SizedBox(height: 8),
                            for (var i = 0; i < 7; i++)
                              _dayRow(look, i, () => setState(() => ago = i)),
                          ]),
                        ),
                      ),
                    ]),
                  ),
                ]),
        ),
      ),
    );
  }
}
