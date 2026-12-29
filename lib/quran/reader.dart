import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_settings.dart';
import '../l10n.dart';
import 'data.dart';

const warshReciter = 'abdelaziz_sheim_warsh';

const reciters = {
  warshReciter: 'عبد العزيز سحيم (ورش)',
  'ahmed_ibn_ali_al_ajamy_128kbps': 'أحمد بن علي العجمي',
  'Alafasy_128kbps': 'مشاري العفاسي',
  'Husary_128kbps': 'محمود خليل الحصري',
  'Minshawy_Murattal_128kbps': 'محمد صديق المنشاوي',
  'Abdul_Basit_Murattal_192kbps': 'عبد الباسط عبد الصمد',
};

class ReaderPage extends StatefulWidget {
  const ReaderPage(this.quran, this.store, this.initial,
      {super.key, this.focus});
  final Quran quran;
  final QuranStore store;
  final int initial;
  final int? focus;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late int page = widget.initial;
  late int? focus = widget.focus;
  late final controller = PageController(initialPage: widget.initial - 1);
  final taps = <int, TapGestureRecognizer>{};

  QuranStore get store => widget.store;
  Quran get quran => widget.quran;

  @override
  void initState() {
    super.initState();
    store.lastPage = page;
  }

  @override
  void dispose() {
    controller.dispose();
    for (final t in taps.values) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _audio(String method, Map<String, Object> args,
      [String? done]) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await nativeChannel.invokeMethod<void>(method, args);
      if (done != null) {
        messenger.showSnackBar(SnackBar(content: Text(tr(done))));
      }
    } on PlatformException catch (e) {
      messenger.showSnackBar(
          SnackBar(content: Text(tr('حدث خطأ: {}', e.message))));
    }
  }

  Map<String, Object> _args(Ayah a) => {
        'reciter': store.reciter,
        'surah': a.surah,
        'from': a.number,
        'to': quran.count(a.surah),
      };

  void _details(Ayah a) {
    setState(() => focus = a.index);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .7,
        builder: (_, scroll) => StatefulBuilder(
          builder: (_, refresh) => FutureBuilder(
            future: Future.wait([loadTafsir(), loadGharib()]),
            builder: (_, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final tafsir = (snap.data![0] as List<String>)[a.index];
              final words = (snap.data![1]
                  as Map<String, dynamic>)['${a.index}'] as String?;
              final fav = store.favorites.contains(a.index);
              return ListView(
                  controller: scroll,
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                        '${quran.names[a.surah - 1]} - ${tr('الآية {}', a.number)}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Wrap(children: [
                      IconButton(
                          tooltip: tr('المفضلة'),
                          icon: Icon(fav ? Icons.favorite : Icons.favorite_border),
                          onPressed: () async {
                            await store.toggleFavorite(a.index);
                            refresh(() {});
                          }),
                      IconButton(
                          tooltip: tr('استماع'),
                          icon: const Icon(Icons.play_arrow),
                          onPressed: () => _audio('quranPlay', _args(a))),
                      IconButton(
                          tooltip: tr('نسخ'),
                          icon: const Icon(Icons.copy),
                          onPressed: () => Clipboard.setData(ClipboardData(
                              text:
                                  '${a.plain}\n[${quran.names[a.surah - 1]}: ${a.number}]'))),
                    ]),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(a.text,
                                style: const TextStyle(
                                    fontFamily: 'Hafs', fontSize: 26)),
                            const Divider(),
                            const Text('التفسير الميسر',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            Text(tafsir, style: const TextStyle(height: 1.8)),
                            const Divider(),
                            const Text('غريب القرآن (ابن الهائم)',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            Text(words ?? 'لا يوجد شرح غريب لهذه الآية في هذا المصدر.',
                                style: const TextStyle(height: 1.8)),
                          ]),
                    ),
                  ]);
            },
          ),
        ),
      ),
    );
  }

  void _options() => showModalBottomSheet<void>(
        context: context,
        builder: (c) => StatefulBuilder(
          builder: (_, refresh) => SafeArea(
            child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                children: [
                  Text(tr('حجم الخط')),
                  Slider(
                      min: 18,
                      max: 44,
                      value: store.size,
                      onChanged: (v) {
                        setState(() => store.size = v);
                        refresh(() {});
                      }),
                  Text(tr('القارئ')),
                  DropdownButton<String>(
                      isExpanded: true,
                      value: store.reciter,
                      items: [
                        for (final r in reciters.entries)
                          DropdownMenuItem(value: r.key, child: Text(r.value))
                      ],
                      onChanged: (v) {
                        store.reciter = v!;
                        refresh(() {});
                      }),
                  if (store.reciter == warshReciter)
                    Text(tr('تلاوة برواية ورش تبدأ من أول السورة، والنص المعروض برواية حفص.')),
                  ListTile(
                      leading: const Icon(Icons.download),
                      title: Text(tr('تحميل تلاوة السورة الحالية')),
                      onTap: () {
                        final a = quran.page(page).first;
                        Navigator.pop(c);
                        _audio('quranDownload', {..._args(a), 'from': 1},
                            'اكتمل التحميل');
                      }),
                ]),
          ),
        ),
      );

  Widget _page(int number) {
    final look = Theme.of(context).colorScheme;
    final spans = <InlineSpan>[];
    final blocks = <Widget>[];
    void flush() {
      if (spans.isEmpty) return;
      blocks.add(Text.rich(TextSpan(children: List.of(spans)),
          textAlign: TextAlign.justify,
          style: TextStyle(
              fontFamily: 'Hafs', fontSize: store.size, height: 1.9)));
      spans.clear();
    }

    final ayat = quran.page(number);
    for (final a in ayat) {
      if (a.number == 1) {
        flush();
        blocks.add(Card(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
                'سُورَةُ ${quran.names[a.surah - 1]}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20)),
          ),
        ));
        if (a.surah != 1 && a.surah != 9) {
          // البسملة من نص الآية الأولى للفاتحة نفسه، دون رقمها.
          final basmala = quran.ayat.first.text;
          blocks.add(Text(
              basmala.substring(0, basmala.lastIndexOf('\u00a0')),
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Hafs', fontSize: store.size)));
        }
      }
      final tap = taps.putIfAbsent(
          a.index, () => TapGestureRecognizer()..onTap = () => _details(a));
      spans.add(TextSpan(
          text: '${a.text} ',
          recognizer: tap,
          style: focus == a.index
              ? TextStyle(backgroundColor: look.primaryContainer)
              : null));
    }
    flush();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('${tr('الجزء {}', ayat.first.juz)} • ${tr('الصفحة {}', number)}',
          textAlign: TextAlign.center,
          style: TextStyle(color: look.primary)),
      ...blocks,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final marked = store.bookmarks.contains(page);
    return Scaffold(
      appBar: AppBar(
        title: FittedBox(child: Text(tr('الصفحة {}', page))),
        actions: [
          IconButton(
              tooltip: tr('علامة مرجعية'),
              icon: Icon(marked ? Icons.bookmark : Icons.bookmark_border),
              onPressed: () async {
                await store.toggleBookmark(page);
                setState(() {});
              }),
          IconButton(
              tooltip: tr('الوضع الليلي'),
              icon: Icon(dark ? Icons.light_mode : Icons.dark_mode),
              onPressed: () {
                final s = AppSettings.instance;
                s.themeMode = dark ? ThemeMode.light : ThemeMode.dark;
                s.save();
              }),
          IconButton(
              tooltip: tr('استماع'),
              icon: const Icon(Icons.play_arrow),
              onPressed: () =>
                  _audio('quranPlay', _args(quran.page(page).first))),
          IconButton(
              tooltip: tr('إيقاف'),
              icon: const Icon(Icons.stop),
              onPressed: () => _audio('quranStop', {})),
          IconButton(
              tooltip: tr('الإعدادات'),
              icon: const Icon(Icons.tune),
              onPressed: _options),
        ],
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: PageView.builder(
          controller: controller,
          itemCount: 604,
          onPageChanged: (i) => setState(() {
            page = i + 1;
            store.lastPage = page;
          }),
          itemBuilder: (_, i) => _page(i + 1),
        ),
      ),
    );
  }
}
