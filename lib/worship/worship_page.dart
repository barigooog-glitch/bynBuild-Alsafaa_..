import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n.dart';
import 'worship_model.dart';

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

  @override
  Widget build(BuildContext context) {
    final day = _day(ago);
    return Scaffold(
      appBar: AppBar(title: Text(tr('متابعة العبادات'))),
      body: prefs == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(12), children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton(
                    tooltip: tr('اليوم السابق'),
                    icon: const Icon(Icons.arrow_back),
                    onPressed: ago < 29 ? () => setState(() => ago++) : null),
                Text(ago == 0 ? tr('اليوم') : _label(day)),
                IconButton(
                    tooltip: tr('اليوم التالي'),
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: ago > 0 ? () => setState(() => ago--) : null),
              ]),
              LinearProgressIndicator(
                  value: log.count(day) / worships.length),
              for (final item in worships)
                CheckboxListTile(
                  title: Text(tr(item)),
                  value: log.done(day, item),
                  onChanged: (_) {
                    setState(() => log.toggle(day, item));
                    prefs!.setString(_key, log.encode());
                  },
                ),
              const Divider(),
              Text(tr('آخر 7 أيام')),
              for (var i = 0; i < 7; i++)
                ListTile(
                  dense: true,
                  title: Text(_label(_day(i))),
                  trailing: Text('${log.count(_day(i))} / ${worships.length}'),
                ),
            ]),
    );
  }
}
