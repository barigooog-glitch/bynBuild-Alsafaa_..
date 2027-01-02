import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
        length: 4,
        child: Scaffold(
          appBar: AppBar(
            title: Text(tr('دليل الحج والعمرة')),
            bottom: TabBar(tabs: [
              for (final t in ['العمرة', 'الحج', 'الأدعية', 'فوائد'])
                Tab(text: tr(t)),
            ]),
          ),
          body: TabBarView(children: [
            _steps('u', umrahSteps),
            _steps('h', hajjSteps),
            ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: hajjDuas.length,
              itemBuilder: (context, i) => _DuaCard(i + 1, hajjDuas[i]),
            ),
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

class _DuaCard extends StatelessWidget {
  const _DuaCard(this.number, this.item);
  final int number;

  /// (الموضع، الدعاء، الشرح وآخره المصدر بين قوسين).
  final (String, String, String) item;

  @override
  Widget build(BuildContext context) {
    final (place, dua, note) = item;
    final colors = Theme.of(context).colorScheme;
    final open = note.lastIndexOf('(');
    final explanation = note.substring(0, open).trim();
    final source = note.substring(open + 1, note.length - 1);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                CircleAvatar(radius: 14, child: Text('$number')),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(place,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                ),
                IconButton(
                  tooltip: tr('نسخ'),
                  icon: const Icon(Icons.copy, size: 20),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(
                        ClipboardData(text: '$dua\n($source)'));
                    messenger.showSnackBar(
                        SnackBar(content: Text(tr('تم النسخ'))));
                  },
                ),
              ]),
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(dua,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 22,
                        height: 2,
                        color: colors.onPrimaryContainer)),
              ),
              Text(explanation, style: const TextStyle(height: 1.8)),
              const SizedBox(height: 6),
              Text('المصدر: $source',
                  style: TextStyle(fontSize: 12, color: colors.primary)),
            ],
          ),
        ),
      ),
    );
  }
}
