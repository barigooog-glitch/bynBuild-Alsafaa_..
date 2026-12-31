import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../quran/data.dart' show normalize;

const bookTitle = 'غزوات الرسول محمد ﷺ';
const _paper = Color(0xFFFBF5E6), _ink = Color(0xFF2B2113), _gold = Color(0xFF9C7A2E);

String _text(Map c) =>
    [...(c['parts'] as Map).values, ...c['text'] as List].join(' ');

Widget _page(String title, Widget body, [List<Widget>? actions]) => Directionality(
      textDirection: TextDirection.rtl,
      child: Theme(
        data: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: _gold)),
        child: Scaffold(
          backgroundColor: _paper,
          appBar: AppBar(title: Text(title), backgroundColor: _paper, actions: actions),
          body: SafeArea(child: body),
        ),
      ),
    );

class GhazawatPage extends StatefulWidget {
  const GhazawatPage(
      {super.key,
      this.title = bookTitle,
      this.asset = 'assets/data/ghazawat.json',
      this.tag = 'ghz'});
  final String title, asset, tag;
  @override
  State<GhazawatPage> createState() => _GhazawatState();
}

class _GhazawatState extends State<GhazawatPage> {
  List<Map> chapters = [];
  SharedPreferences? prefs;
  String query = '';
  List<String> index = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final source = await rootBundle.loadString(widget.asset);
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      chapters = (jsonDecode(source) as List).cast<Map>();
      prefs = p;
      index = [for (final c in chapters) normalize('${c['title']} ${_text(c)}')];
    });
  }

  Future<void> _open(int i, [double offset = 0]) async {
    await Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => _Chapter(chapters[i], offset, prefs!, widget.tag)));
    if (mounted) setState(() {});
  }

  /// الموضع محفوظ بالصيغة «رقم الفصل:الإزاحة».
  Widget _saved(String label, IconData icon, String value) {
    final v = value.split(':');
    final i = chapters.indexWhere((c) => c['title'] == v.first);
    if (i < 0) return const SizedBox();
    return ListTile(
      leading: Icon(icon, color: _gold),
      title: Text('$label: ${chapters[i]['title']}'),
      onTap: () => _open(i, double.tryParse(v.last) ?? 0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = normalize(query.trim());
    final last = prefs?.getString('${widget.tag}_last');
    return _page(
      widget.title,
      prefs == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(12), children: [
              TextField(
                decoration: const InputDecoration(
                    labelText: 'البحث في الكتاب', prefixIcon: Icon(Icons.search)),
                onChanged: (v) => setState(() => query = v),
              ),
              if (last != null) _saved('متابعة القراءة', Icons.history, last),
              for (final b in prefs!.getStringList('${widget.tag}_marks') ?? <String>[])
                _saved('علامة', Icons.bookmark, b),
              const Divider(color: _gold),
              for (var i = 0; i < chapters.length; i++)
                if (index[i].contains(q))
                  Card(
                    color: _paper,
                    shape: RoundedRectangleBorder(
                        side: const BorderSide(color: _gold),
                        borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      leading: CircleAvatar(child: Text('${i + 1}')),
                      title: Text('${chapters[i]['title']}'),
                      subtitle: chapters[i]['date'] == ''
                          ? null
                          : Text('${chapters[i]['date']}'),
                      onTap: () => _open(i),
                    ),
                  ),
            ]),
    );
  }
}

class _Chapter extends StatefulWidget {
  const _Chapter(this.chapter, this.offset, this.prefs, this.tag);
  final String tag;
  final Map chapter;
  final double offset;
  final SharedPreferences prefs;
  @override
  State<_Chapter> createState() => _ChapterState();
}

class _ChapterState extends State<_Chapter> {
  late final scroll = ScrollController(initialScrollOffset: widget.offset);
  late double size = widget.prefs.getDouble('ghz_size') ?? 20;

  String get position =>
      '${widget.chapter['title']}:${scroll.hasClients ? scroll.offset.round() : widget.offset.round()}';

  @override
  void initState() {
    super.initState();
    widget.prefs.setString('${widget.tag}_last', '${widget.chapter['title']}:${widget.offset.round()}');
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void _zoom(double by) {
    setState(() => size = (size + by).clamp(16, 34).toDouble());
    widget.prefs.setDouble('ghz_size', size);
  }

  List<String> get marks => widget.prefs.getStringList('${widget.tag}_marks') ?? [];
  bool get marked => marks.any((m) => m.startsWith('${widget.chapter['title']}:'));

  void _mark() {
    final list = marks;
    if (marked) {
      list.removeWhere((m) => m.startsWith('${widget.chapter['title']}:'));
    } else {
      list.add(position);
    }
    setState(() {
      widget.prefs.setStringList('${widget.tag}_marks', list);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.chapter;
    Widget head(String t) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 6),
          child: Text('❖ $t ❖',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: size + 2, color: _gold, fontWeight: FontWeight.bold)),
        );
    Widget body(String t) => Text(t,
        textAlign: TextAlign.justify,
        style: TextStyle(fontSize: size, height: 1.9, color: _ink));
    final items = <String>[
      if (c['date'] != '') '§${c['date']}',
      for (final p in (c['parts'] as Map).entries) ...['§${p.key}', '${p.value}'],
      if (c['head'] != '') '§النص من سيرة ابن هشام',
      ...(c['text'] as List).cast<String>(),
      '§المراجع',
      '${c['refs']}',
    ];
    return _page(
      '${c['title']}',
      NotificationListener<ScrollEndNotification>(
        onNotification: (_) {
          widget.prefs.setString('${widget.tag}_last', position);
          return false;
        },
        child: SelectionArea(
          child: ListView.builder(
            controller: scroll,
            padding: const EdgeInsets.all(20),
            itemCount: items.length,
            itemBuilder: (_, i) => items[i].startsWith('§')
                ? head(items[i].substring(1))
                : body(items[i]),
          ),
        ),
      ),
      [
        IconButton(tooltip: 'تصغير الخط', onPressed: () => _zoom(-2), icon: const Icon(Icons.text_decrease)),
        IconButton(tooltip: 'تكبير الخط', onPressed: () => _zoom(2), icon: const Icon(Icons.text_increase)),
        IconButton(tooltip: 'علامة مرجعية', onPressed: _mark, icon: Icon(marked ? Icons.bookmark : Icons.bookmark_border)),
      ],
    );
  }
}
