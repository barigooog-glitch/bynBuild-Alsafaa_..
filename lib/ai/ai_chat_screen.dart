import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../l10n.dart';
import 'ai_client.dart';
import 'ai_sources.dart';

class _Message {
  const _Message(this.role, this.content, {this.sources = 0, this.error = false});
  final String role, content;
  final int sources;
  final bool error;
}

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key, this.surah, this.ayah});
  final int? surah, ayah;

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _client = AiClient();
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_Message>[];
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _error(AiException e) {
    if (e.status == 429 || e.code.contains('RATE_LIMIT')) {
      return tr('المساعد مشغول، انتظر قليلاً ثم أعد المحاولة.');
    }
    if (e.code.contains('MISSING_GEMINI_API_KEY')) {
      return tr('مفتاح الخدمة غير مضبوط على الخادم.');
    }
    if (e.code.contains('BAD_KEY')) {
      return tr('مفتاح الخدمة غير صالح على الخادم.');
    }
    return '${tr('تعذر الحصول على رد.')} (${e.code})';
  }

  /// يشارك السؤال مع تطبيق يختاره المستخدم؛ الجواب يظهر في ذلك التطبيق.
  /// إذا كان الحقل فارغاً (بعد فشل الخادم مثلاً) يُرسل آخر سؤال.
  Future<void> _sendExternal() async {
    final messenger = ScaffoldMessenger.of(context);
    var text = _input.text.trim();
    if (text.isEmpty) {
      final asked = _messages.where((m) => m.role == 'user');
      if (asked.isNotEmpty) text = asked.last.content;
    }
    if (text.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(tr('اكتب سؤالك'))));
      return;
    }
    try {
      final sources =
          await findSources(text, surah: widget.surah, ayah: widget.ayah);
      await nativeChannel.invokeMethod<void>('share', {
        'text': externalPrompt(
          text,
          sources,
          instruction: tr(
              'أجب باختصار، ولا تختلق آية أو حديثاً، وأحِل المسائل الخلافية إلى أهل العلم.'),
          heading: tr('مصادر من تطبيق AL SAFA:'),
        ),
      });
    } catch (e) {
      messenger
          .showSnackBar(SnackBar(content: Text(tr('حدث خطأ: {}', e))));
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    // السجل قبل إضافة السؤال الحالي حتى لا يُرسل مرتين.
    final valid = _messages.where((m) => !m.error).toList();
    final history = [
      for (final m in valid.skip(valid.length > 10 ? valid.length - 10 : 0))
        {'role': m.role, 'content': m.content},
    ];
    _input.clear();
    setState(() {
      _sending = true;
      _messages.add(_Message('user', text));
    });

    _Message answer;
    try {
      final sources =
          await findSources(text, surah: widget.surah, ayah: widget.ayah);
      final reply = await _client.send(
          message: text, language: lang, history: history, sources: sources);
      answer = _Message('assistant', reply, sources: sources.length);
    } on AiException catch (e) {
      answer = _Message('assistant', _error(e), error: true);
    } catch (_) {
      answer = _Message('assistant', tr('تعذر الاتصال. تحقق من الإنترنت.'),
          error: true);
    }
    if (!mounted) return;
    setState(() {
      // فشل السؤال لا يدخل في السجل.
      if (answer.error) {
        _messages[_messages.length - 1] = _Message('user', text, error: true);
      }
      _messages.add(answer);
      _sending = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('مساعد الصفا')),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: tr('مسح المحادثة'),
            onPressed:
                _sending ? null : () => setState(() => _messages.clear()),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            tr('يُرسل سؤالك إلى خادم ذكاء اصطناعي، وقد يخطئ. راجع أهل العلم.'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.all(12),
            itemCount: _messages.length,
            itemBuilder: (context, i) {
              final m = _messages[i];
              final user = m.role == 'user';
              return Align(
                alignment: user
                    ? AlignmentDirectional.centerStart
                    : AlignmentDirectional.centerEnd,
                child: Card(
                  color: user
                      ? colors.primaryContainer
                      : m.error
                          ? colors.errorContainer
                          : colors.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText(m.content),
                        if (m.sources > 0)
                          Text('${tr('المصادر المرسلة')}: ${m.sources}',
                              style: Theme.of(context).textTheme.labelSmall),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (_sending) const LinearProgressIndicator(minHeight: 2),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextButton.icon(
                onPressed: _sendExternal,
                icon: const Icon(Icons.open_in_new),
                label: Text(tr('أرسل إلى تطبيق ذكاء اصطناعي')),
              ),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    maxLength: 1000,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: tr('اسأل عن تفسير أو معنى كلمة...'),
                      border: const OutlineInputBorder(),
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send)),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}
