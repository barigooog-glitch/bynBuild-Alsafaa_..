import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../extras.dart';
import '../l10n.dart';
import '../quran/data.dart';
import '../quran/reader.dart';
import 'khatma_model.dart';

const _storeKey = 'khatma';
const _durations = [7, 10, 15, 30, 60, 90];

class KhatmaPage extends StatefulWidget {
  const KhatmaPage({super.key});

  @override
  State<KhatmaPage> createState() => _KhatmaPageState();
}

class _KhatmaPageState extends State<KhatmaPage> {
  SharedPreferences? prefs;
  Khatma? khatma;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    Khatma? saved;
    try {
      saved = Khatma.fromJson(jsonDecode(p.getString(_storeKey) ?? 'null'));
    } on FormatException {
      saved = null;
    }
    if (!mounted) return;
    setState(() {
      prefs = p;
      khatma = saved?.rolled(DateTime.now());
    });
    if (khatma != null) await _save(khatma!);
  }

  Future<void> _save(Khatma k) async {
    setState(() => khatma = k);
    await prefs!.setString(_storeKey, jsonEncode(k.toJson()));
  }

  Future<void> _read(int page) async {
    final quran = await Quran.load();
    final store = await QuranStore.open();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
          builder: (c) => Theme(
              data: quranTheme(c), child: ReaderPage(quran, store, page))),
    );
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('حذف الختمة؟')),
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
    if (yes != true || !mounted) return;
    await prefs!.remove(_storeKey);
    if (mounted) setState(() => khatma = null);
  }

  Widget _choose() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(tr('اختر مدة الختمة'),
              style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 12),
          for (final days in _durations)
            Card(
              child: ListTile(
                leading: const Icon(Icons.flag),
                title: Text(tr('{} يوماً', days)),
                subtitle: Text(
                    tr('نحو {} صفحة في اليوم', (mushafPages / days).ceil())),
                onTap: () {
                  final now = DateTime.now();
                  _save(Khatma(
                          days: days,
                          start: DateTime(now.year, now.month, now.day))
                      .rolled(now));
                },
              ),
            ),
        ],
      );

  Widget _progress(Khatma k) {
    final now = DateTime.now();
    final target = k.target(now);
    final done = k.read >= target;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        LinearProgressIndicator(value: k.read / mushafPages, minHeight: 12),
        const SizedBox(height: 8),
        Text(tr('الصفحات المقروءة: {}', '${k.read} / $mushafPages'),
            textAlign: TextAlign.center),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Text(
                  k.finished
                      ? tr('أتممت الختمة، تقبل الله منك')
                      : done
                          ? tr('أتممت ورد اليوم')
                          : tr('ورد اليوم: من صفحة {}',
                              '${k.read + 1} - $target'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
              if (!k.finished) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => _read(k.read + 1),
                  icon: const Icon(Icons.menu_book),
                  label: Text(tr('متابعة القراءة')),
                ),
                if (!done)
                  TextButton(
                    onPressed: () =>
                        _save(k.withRead(target, DateTime.now())),
                    child: Text(tr('تسجيل الورد كمقروء')),
                  ),
              ],
            ]),
          ),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(
              tooltip: tr('صفحة أقل'),
              onPressed: k.read > 0
                  ? () => _save(k.withRead(k.read - 1, DateTime.now()))
                  : null,
              icon: const Icon(Icons.remove_circle_outline)),
          Text(tr('تعديل الصفحات')),
          IconButton(
              tooltip: tr('صفحة أكثر'),
              onPressed: !k.finished
                  ? () => _save(k.withRead(k.read + 1, DateTime.now()))
                  : null,
              icon: const Icon(Icons.add_circle_outline)),
        ]),
        TextButton.icon(
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline),
            label: Text(tr('حذف الختمة'))),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('الختمة'))),
        body: prefs == null
            ? const Center(child: CircularProgressIndicator())
            : khatma == null
                ? _choose()
                : _progress(khatma!),
      );
}
