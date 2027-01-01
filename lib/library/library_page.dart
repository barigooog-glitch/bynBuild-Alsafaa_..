import '../ads.dart';
import 'package:flutter/material.dart';

import '../l10n.dart';
import '../quran/data.dart';
import 'content.dart';
import 'ghazawat_page.dart';
import 'sahih_page.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final sections = <String, List<Entry>>{};
  bool loading = true;
  String query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// فشل قسم واحد لا يعطل بقية المكتبة.
  Future<void> _load() async {
    for (final id in hadithBooks.keys) {
      try {
        sections[hadithBooks[id]!] = await loadHadiths(id);
      } catch (_) {
        sections[hadithBooks[id]!] = const [];
      }
    }
    sections['السيرة النبوية'] = seerah;
    try {
      sections['قصص الأنبياء'] = prophetEntries(await Quran.load());
    } catch (_) {
      sections['قصص الأنبياء'] = const [];
    }
    if (mounted) setState(() => loading = false);
  }

  void _open(Widget page) => Navigator.push(
      context, MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final found = searchEntries(sections.values.expand((e) => e), query);
    return Scaffold(
      appBar: AppBar(title: Text(tr('المكتبة الإسلامية'))),
      bottomNavigationBar: const AdBanner(),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  decoration: InputDecoration(
                    labelText: tr('البحث داخل المحتوى'),
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => query = v.trim()),
                ),
              ),
              Expanded(
                child: query.length >= 2
                    ? found.isEmpty
                        ? Center(child: Text(tr('لا توجد نتائج')))
                        : EntryList(found)
                    : ListView(children: [
                        for (final b in sahihBooks.entries)
                          ListTile(
                            leading: const Icon(Icons.menu_book),
                            title: Text(b.value),
                            onTap: () => _open(SahihPage(b.key)),
                          ),
                        ListTile(
                          leading: const Icon(Icons.auto_stories),
                          title: const Text(bookTitle),
                          onTap: () => _open(const GhazawatPage()),
                        ),
                        ListTile(
                          leading: const Icon(Icons.auto_stories),
                          title: const Text('السيرة النبوية المفصلة'),
                          onTap: () => _open(const GhazawatPage(
                              title: 'السيرة النبوية المفصلة',
                              asset: 'assets/data/seerah.json',
                              tag: 'seera')),
                        ),
                        for (final s in sections.entries)
                          ListTile(
                            leading: const Icon(Icons.menu_book),
                            title: Text(tr(s.key)),
                            subtitle: s.value.isEmpty
                                ? Text(tr('المحتوى غير متوفر في هذه النسخة'))
                                : null,
                            trailing: Text('${s.value.length}'),
                            enabled: s.value.isNotEmpty,
                            onTap: () => _open(Scaffold(
                              appBar: AppBar(title: Text(tr(s.key))),
                              body: EntryList(s.value),
                            )),
                          ),
                      ]),
              ),
            ]),
    );
  }
}

class EntryList extends StatelessWidget {
  const EntryList(this.entries, {super.key});
  final List<Entry> entries;

  @override
  Widget build(BuildContext context) => ListView.builder(
        itemCount: entries.length,
        itemBuilder: (context, i) {
          final e = entries[i];
          return ListTile(
            title: Text(e.title, textDirection: TextDirection.rtl),
            subtitle: Text(e.body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: Text(e.title)),
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: SelectableText(e.body,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.justify,
                        style: const TextStyle(fontSize: 20, height: 1.9)),
                  ),
                ),
              ),
            ),
          );
        },
      );
}
