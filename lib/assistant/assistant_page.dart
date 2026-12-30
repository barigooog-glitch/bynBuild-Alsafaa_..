import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_settings.dart';
import '../extras.dart';
import '../l10n.dart';
import '../quran/data.dart';
import 'assistant_api.dart';

class _Message {
  _Message.user(this.text) : answer = null;
  _Message.assistant(AssistantAnswer this.answer) : text = answer.answer;
  final String text;
  final AssistantAnswer? answer;
}

class AssistantPage extends StatefulWidget {
  const AssistantPage({super.key, this.api = const AssistantApi()});
  final AssistantApi api;

  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  static const _consentKey = 'assistant_consent';
  static const _examples = [
    'ما هي أركان الوضوء؟',
    'ما حكم صلاة الوتر؟',
    'ما فضل الصدقة؟',
  ];

  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_Message>[];
  Quran? _quran;
  List<String>? _tafsir;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadTexts();
  }

  /// نصوص الآيات والتفسير من ملفات التطبيق، لا من الذكاء الاصطناعي.
  Future<void> _loadTexts() async {
    final quran = await Quran.load();
    final tafsir = await loadTafsir();
    if (!mounted) return;
    setState(() {
      _quran = quran;
      _tafsir = tafsir;
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _say(String key) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(tr(key))));

  Future<bool> _consent() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_consentKey) == true) return true;
    if (!mounted) return false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('قبل أن تسأل')),
        content: SingleChildScrollView(
          child: Text(tr(
              'يُرسل سؤالك عبر الإنترنت إلى خدمة Google Gemini، وقد تُستعمل الأسئلة لتحسين منتجاتها. لا تكتب اسمك أو معلومات خاصة.\n\nالمساعد ذكاء اصطناعي قد يخطئ، وليس مفتياً.')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(tr('إلغاء'))),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(tr('موافق'))),
        ],
      ),
    );
    if (ok != true) return false;
    await prefs.setBool(_consentKey, true);
    return true;
  }

  Future<void> _send([String? example]) async {
    final question = (example ?? _input.text).trim();
    if (question.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      if (!await _consent()) return;
      if (!mounted) return;
      final history = <Turn>[
        for (final m in _messages) (user: m.answer == null, text: m.text),
      ];
      setState(() {
        _messages.add(_Message.user(question));
        _input.clear();
      });
      _toEnd();
      try {
        final answer =
            await widget.api.ask(question, lang: lang, history: history);
        if (!mounted) return;
        setState(() => _messages.add(_Message.assistant(answer)));
        _toEnd();
      } on AssistantException catch (e) {
        if (!mounted) return;
        // نعيد السؤال إلى حقل الكتابة ليسهل إرساله من جديد.
        setState(() {
          _messages.removeLast();
          _input.text = question;
        });
        _say(switch (e.error) {
          AssistantError.notConfigured => 'المساعد غير مفعّل في هذه النسخة',
          AssistantError.network => 'تعذر الاتصال. تحقق من الإنترنت',
          AssistantError.busy => 'المساعد مشغول الآن. حاول بعد قليل',
          AssistantError.server => 'تعذر الحصول على جواب. حاول مرة أخرى',
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      });

  Future<void> _verify(Hadith h) async {
    final words = h.text.split(RegExp(r'\s+')).take(8).join(' ');
    try {
      await nativeChannel.invokeMethod<void>('openUrl', {
        'url':
            'https://dorar.net/hadith/search?st=w&q=${Uri.encodeQueryComponent(words)}',
      });
    } on PlatformException {
      if (mounted) _say('تعذر فتح المتصفح');
    }
  }

  Widget _heading(Look look, String text) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(tr(text),
            style: TextStyle(fontWeight: FontWeight.bold, color: look.ink)),
      );

  Widget _notice(Look look, IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: Look.brown),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: TextStyle(color: look.ink))),
          ],
        ),
      );

  List<Widget> _verses(Look look, AssistantAnswer answer) {
    final quran = _quran, tafsir = _tafsir;
    if (quran == null || tafsir == null || answer.quran.isEmpty) return [];
    final found = <Ayah>[];
    var missing = false;
    for (final r in answer.quran.take(8)) {
      final ayah = quran.find(r.surah, r.ayah);
      if (ayah == null) {
        missing = true;
      } else if (!found.contains(ayah)) {
        found.add(ayah);
      }
    }
    return [
      _heading(look, 'من القرآن الكريم'),
      for (final a in found) ...[
        Text(a.text,
            textDirection: TextDirection.rtl,
            style: TextStyle(
                fontFamily: 'Hafs',
                fontSize: 24,
                height: 1.9,
                color: look.ink)),
        Text('[${quran.names[a.surah - 1]}: ${a.number}]',
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Look.brown)),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          shape: const Border(),
          title: const Text('التفسير الميسر'),
          children: [
            Text(tafsir[a.index],
                textDirection: TextDirection.rtl,
                style: TextStyle(height: 1.8, color: look.ink)),
          ],
        ),
      ],
      if (missing)
        _notice(look, Icons.error_outline,
            tr('أُشير إلى آية غير موجودة في المصحف فحُذفت')),
      _notice(look, Icons.info_outline,
          tr('نص الآيات من المصحف المخزن؛ تأكد من وجه الاستدلال بها.')),
    ];
  }

  Widget _answerCard(Look look, AssistantAnswer a) {
    final certainty = switch (a.certainty) {
      'high' => 'عالية',
      'medium' => 'متوسطة',
      _ => 'ضعيفة',
    };
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectableText(a.answer,
              style: TextStyle(height: 1.8, color: look.ink)),
          ..._verses(look, a),
          if (a.hadith.isNotEmpty) ...[
            _heading(look, 'من السنة'),
            _notice(look, Icons.warning_amber,
                tr('الأحاديث منقولة بالذكاء الاصطناعي: تحقق من نصها ودرجتها.')),
            for (final h in a.hadith) ...[
              const SizedBox(height: 8),
              SelectableText(h.text,
                  style: TextStyle(height: 1.8, color: look.ink)),
              Text(
                  [h.source, h.number, h.grade]
                      .where((s) => s.isNotEmpty)
                      .join(' • '),
                  style: const TextStyle(color: Look.brown)),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => _verify(h),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: Text(tr('تحقق في الدرر السنية')),
                ),
              ),
            ],
          ],
          if (a.ikhtilaf)
            _notice(
                look,
                Icons.balance,
                a.ikhtilafDetails.isEmpty
                    ? tr('في المسألة خلاف فقهي')
                    : '${tr('في المسألة خلاف فقهي')}: ${a.ikhtilafDetails}'),
          _notice(look, Icons.verified_outlined,
              tr('درجة الثقة: {}', tr(certainty))),
          if (a.referToScholar || a.certainty == 'low')
            _notice(look, Icons.school,
                tr('راجع عالماً موثوقاً أو دار الإفتاء قبل العمل بهذا الجواب.')),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: IconButton(
              tooltip: tr('نسخ'),
              icon: const Icon(Icons.copy, size: 20),
              onPressed: () => Clipboard.setData(ClipboardData(text: a.answer)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _welcome(Look look) => Column(
        children: [
          const Icon(Icons.auto_awesome, size: 56, color: Look.brown),
          const SizedBox(height: 8),
          Text(
            tr('اسأل عن أمور دينك، وستظهر الأدلة والمراجع مع الجواب.'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, color: look.ink),
          ),
          const SizedBox(height: 8),
          if (!widget.api.configured)
            _notice(
                look, Icons.cloud_off, tr('المساعد غير مفعّل في هذه النسخة'))
          else
            for (final q in _examples)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: ActionChip(
                    label: Text(tr(q)), onPressed: () => _send(tr(q))),
              ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Scaffold(
      backgroundColor: look.background,
      appBar: AppBar(title: Text(tr('المساعد الإسلامي الذكي'))),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.all(12),
                children: [
                  if (_messages.isEmpty) _welcome(look),
                  for (final m in _messages)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: m.answer == null
                          ? Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Panel(
                                selected: true,
                                child: Text(m.text,
                                    style:
                                        const TextStyle(color: Colors.white)),
                              ),
                            )
                          : _answerCard(look, m.answer!),
                    ),
                ],
              ),
            ),
            if (_busy) const LinearProgressIndicator(),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: maxQuestionLength,
                      decoration: InputDecoration(
                          hintText: tr('اكتب سؤالك'),
                          counterText: '',
                          border: const OutlineInputBorder()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: tr('إرسال'),
                    onPressed: _busy || !widget.api.configured ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
