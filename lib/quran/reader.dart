import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_settings.dart';
import '../l10n.dart';
import 'data.dart';
import 'player_bar.dart';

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

  /// يبدأ من الآية المظللة إن كانت في الصفحة، وإلا من أول الصفحة.
  void _play() {
    final ayat = quran.page(page);
    final a = ayat.firstWhere((x) => x.index == focus, orElse: () => ayat.first);
    _audio('quranPlay', _args(a));
  }

  /// يظلل الآية المتلوّة ويقلب الصفحة إذا كان القارئ يتابعها.
  void _follow(int surah, int number) {
    final a = quran.find(surah, number);
    if (a == null) return;
    // يتابع القارئُ التلاوةَ إذا كانت الآية المظللة في الصفحة المعروضة.
    final following = quran.page(page).any((x) => x.index == focus);
    setState(() => focus = a.index);
    if (following && a.page != page) {
      controller.animateToPage(a.page - 1,
          duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
    }
  }

  Future<void> _chooseReciter() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.75),
          child: ListView(shrinkWrap: true, children: [
            ListTile(
                title: Text(tr('اختر القارئ'),
                    style: const TextStyle(fontWeight: FontWeight.bold))),
            for (final r in reciters.entries)
              ListTile(
                leading: const Icon(Icons.record_voice_over),
                title: Text(r.value),
                subtitle: r.key == warshReciter
                    ? Text(tr(
                        'تلاوة برواية ورش تبدأ من أول السورة، والنص المعروض برواية حفص.'))
                    : null,
                selected: store.reciter == r.key,
                trailing: store.reciter == r.key
                    ? const Icon(Icons.check_circle)
                    : null,
                onTap: () => Navigator.pop(c, r.key),
              ),
          ]),
        ),
      ),
    );
    if (chosen == null || chosen == store.reciter || !mounted) return;
    setState(() => store.reciter = chosen);
    // التلاوة الجارية تستمر من الآية نفسها بصوت القارئ الجديد.
    final status =
        await nativeChannel.invokeMapMethod<String, Object?>('quranStatus');
    if (status == null || !mounted) return;
    final surah = status['surah'] as int;
    await _audio('quranPlay', {
      'reciter': chosen,
      'surah': surah,
      'from': status['ayah'] as int,
      'to': quran.count(surah),
    });
  }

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
                          onPressed: () async {
                            final code = store.translation(lang);
                            final meaning = code.isEmpty
                                ? ''
                                : '\n${(await loadTranslation(code))[a.index]}';
                            await Clipboard.setData(ClipboardData(
                                text:
                                    '${a.plain}$meaning\n[${quran.names[a.surah - 1]}: ${a.number}]'));
                          }),
                    ]),
                    Text(a.text,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                            fontFamily: 'Hafs', fontSize: 26)),
                    const Divider(),
                    Text(tr('ترجمة المعاني'),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    DropdownButton<String>(
                        isExpanded: true,
                        value: store.translation(lang),
                        items: [
                          DropdownMenuItem(
                              value: '', child: Text(tr('بدون ترجمة'))),
                          for (final t in translators.entries)
                            DropdownMenuItem(
                                value: t.key, child: Text(t.value)),
                        ],
                        onChanged: (v) async {
                          await store.setTranslation(v!);
                          refresh(() {});
                        }),
                    if (store.translation(lang).isNotEmpty)
                      FutureBuilder<List<String>>(
                        key: ValueKey(store.translation(lang)),
                        future: loadTranslation(store.translation(lang)),
                        builder: (_, meaning) => meaning.hasData
                            ? Text(meaning.data![a.index],
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                    fontSize: 17, height: 1.6))
                            : const LinearProgressIndicator(),
                      ),
                    const Divider(),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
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

  Future<void> _options() async {
    await showModalBottomSheet<void>(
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
    // اسم القارئ في المشغل قد يكون تغير من الإعدادات.
    if (mounted) setState(() {});
  }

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
              tooltip: tr('اختر القارئ'),
              icon: const Icon(Icons.record_voice_over),
              onPressed: _chooseReciter),
          IconButton(
              tooltip: tr('الإعدادات'),
              icon: const Icon(Icons.tune),
              onPressed: _options),
        ],
      ),
      bottomNavigationBar: PlayerBar(
        reciterName: reciters[store.reciter] ?? store.reciter,
        surahNames: quran.names,
        onPlay: _play,
        onReciter: _chooseReciter,
        onAyah: _follow,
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
