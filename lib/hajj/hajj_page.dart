import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n.dart';
import 'hajj_content.dart';

const _storeKey = 'hajj_done';

class HajjPage extends StatefulWidget {
  const HajjPage({super.key});

  @override
  State<HajjPage> createState() => _HajjPageState();
}

class _HajjPageState extends State<HajjPage> {
  SharedPreferences? prefs;
  Set<String> done = {};

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        prefs = p;
        done = {...?p.getStringList(_storeKey)};
      });
    });
  }

  void _toggle(String id, bool value) {
    setState(() => value ? done.add(id) : done.remove(id));
    prefs?.setStringList(_storeKey, done.toList());
  }

  Widget _steps(String prefix, List<(String, String)> steps) =>
      ListView(padding: const EdgeInsets.all(8), children: [
        for (final (i, (title, body)) in steps.indexed)
          Card(
            child: ExpansionTile(
              leading: Checkbox(
                value: done.contains('$prefix$i'),
                onChanged: (v) => _toggle('$prefix$i', v!),
              ),
              title: Text(title, textDirection: TextDirection.rtl),
              childrenPadding: const EdgeInsets.all(16),
              children: [
                Text(body,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(fontSize: 18, height: 1.9)),
              ],
            ),
          ),
        TextButton.icon(
          onPressed: () {
            setState(() => done.removeWhere((x) => x.startsWith(prefix)));
            prefs?.setStringList(_storeKey, done.toList());
          },
          icon: const Icon(Icons.restart_alt),
          label: Text(tr('إعادة ضبط العلامات')),
        ),
      ]);

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Text(tr('دليل الحج والعمرة')),
            bottom: TabBar(tabs: [
              for (final t in ['العمرة', 'الحج', 'فوائد'])
                Tab(text: tr(t)),
            ]),
          ),
          body: TabBarView(children: [
            _steps('u', umrahSteps),
            _steps('h', hajjSteps),
            ListView(padding: const EdgeInsets.all(16), children: [
              for (final (title, body) in hajjNotes)
                ListTile(
                  title: Text(title, textDirection: TextDirection.rtl),
                  subtitle: Text(body,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(fontSize: 17, height: 1.8)),
                ),
            ]),
          ]),
        ),
      );
}
