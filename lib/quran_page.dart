import 'extras.dart';
import 'package:flutter/material.dart';

import 'l10n.dart';
import 'quran/data.dart';
import 'quran/reader.dart';

/// فهرس المصحف: السور والأجزاء والأحزاب والمحفوظات والبحث.
class QuranPage extends StatefulWidget {
  const QuranPage({super.key, this.initialTab = 0});

  /// 3 لفتح المحفوظات مباشرة.
  final int initialTab;

  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> {
  Quran? quran;
  QuranStore? store;
  String query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final q = await Quran.load();
    final s = await QuranStore.open();
    if (mounted) {
      setState(() {
        quran = q;
        store = s;
      });
    }
  }

  Future<void> _open(int page, [int? ayah]) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
          builder: (c) => Theme(
              data: quranTheme(c),
              child: ReaderPage(quran!, store!, page, focus: ayah))),
    );
    if (mounted) setState(() {});
  }

  Widget _tile(String title, String subtitle, int page,
          {int? ayah, String? lead}) =>
      ListTile(
        leading: lead == null ? null : CircleAvatar(child: Text(lead)),
        title: Text(title),
        subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        onTap: () => _open(page, ayah),
      );

  Widget _ayahTile(Ayah a) => _tile(
      '${quran!.names[a.surah - 1]} - ${tr('الآية {}', a.number)}',
      a.plain,
      a.page,
      ayah: a.index);

  Widget _results() {
    final q = normalize(query);
    final surahs = [
      for (var i = 0; i < quran!.names.length; i++)
        if (normalize(quran!.names[i]).contains(q)) i + 1
    ];
    final found =
        quran!.ayat.where((a) => normalize(a.plain).contains(q)).toList();
    return ListView.builder(
      itemCount: surahs.length + found.length,
      itemBuilder: (context, i) => i < surahs.length
          ? _surahTile(surahs[i])
          : _ayahTile(found[i - surahs.length]),
    );
  }

  Widget _surahTile(int s) {
    final first = quran!.find(s, 1)!;
    return _tile(tr('سورة {}', quran!.names[s - 1]),
        tr('الصفحة {}', first.page), first.page,
        ayah: first.index, lead: '$s');
  }

  Widget _saved() {
    final marks = store!.bookmarks;
    final favs = store!.favorites;
    if (marks.isEmpty && favs.isEmpty) {
      return Center(child: Text(tr('لا توجد محفوظات بعد')));
    }
    return ListView(children: [
      for (final p in marks)
        _tile(tr('الصفحة {}', p), tr('علامة مرجعية'), p),
      for (final i in favs) _ayahTile(quran!.ayat[i]),
    ]);
  }

  Future<void> _jump() async {
    final page = TextEditingController();
    final number = TextEditingController();
    var surah = 1;
    final target = await showDialog<(int, int?)>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('الانتقال إلى')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: page,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: tr('رقم الصفحة (1-604)')),
            ),
            DropdownButtonFormField<int>(
              initialValue: surah,
              isExpanded: true,
              items: [
                for (var i = 0; i < 114; i++)
                  DropdownMenuItem(
                      value: i + 1, child: Text('${i + 1}. ${quran!.names[i]}'))
              ],
              onChanged: (v) => surah = v!,
            ),
            TextField(
              controller: number,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: tr('رقم الآية')),
            ),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: Text(tr('إلغاء'))),
          FilledButton(
            onPressed: () {
              final p = int.tryParse(page.text);
              if (p != null) {
                if (p >= 1 && p <= 604) Navigator.pop(c, (p, null));
                return;
              }
              final a = quran!.find(surah, int.tryParse(number.text) ?? 1);
              if (a != null) Navigator.pop(c, (a.page, a.index));
            },
            child: Text(tr('تأكيد')),
          ),
        ],
      ),
    );
    if (target != null && mounted) await _open(target.$1, target.$2);
  }

  @override
  Widget build(BuildContext context) {
    if (quran == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final q = quran!;
    return DefaultTabController(
      length: 4,
      initialIndex: widget.initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('القرآن الكريم')),
          actions: [
            IconButton(
                tooltip: tr('الانتقال إلى'),
                icon: const Icon(Icons.shortcut),
                onPressed: _jump),
            IconButton(
                tooltip: tr('متابعة القراءة'),
                icon: const Icon(Icons.history),
                onPressed: () => _open(store!.lastPage)),
          ],
          bottom: TabBar(tabs: [
            for (final t in ['السور', 'الأجزاء', 'الأحزاب', 'المحفوظات'])
              Tab(child: FittedBox(child: Text(tr(t))))
          ]),
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: tr('ابحث عن سورة أو آية')),
              onChanged: (v) => setState(() => query = v.trim()),
            ),
          ),
          Expanded(
            child: query.length >= 2
                ? _results()
                : TabBarView(children: [
                    ListView.builder(
                        itemCount: 114,
                        itemBuilder: (_, i) => _surahTile(i + 1)),
                    ListView.builder(
                        itemCount: 30,
                        itemBuilder: (_, i) {
                          final a = q.ayat.firstWhere((a) => a.juz == i + 1);
                          return _tile(tr('الجزء {}', i + 1),
                              tr('الصفحة {}', a.page), a.page,
                              ayah: a.index, lead: '${i + 1}');
                        }),
                    ListView.builder(
                        itemCount: 60,
                        itemBuilder: (_, i) {
                          final a = q.ayat[q.hizb[i]];
                          return _tile(tr('الحزب {}', i + 1),
                              tr('الصفحة {}', a.page), a.page,
                              ayah: a.index, lead: '${i + 1}');
                        }),
                    _saved(),
                  ]),
          ),
        ]),
      ),
    );
  }
}
