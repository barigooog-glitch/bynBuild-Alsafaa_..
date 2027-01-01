import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_settings.dart';
import '../l10n.dart';
import 'ai_client.dart';
import 'ai_sources.dart';
import 'ai_style.dart';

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
    _scrollToEnd();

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
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  Widget _bubble(AiStyle style, _Message m) {
    final user = m.role == 'user';
    final text = SelectableText(
      m.content,
      style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.7),
    );
    if (user) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          margin: const EdgeInsetsDirectional.only(bottom: 14, end: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: style.box(m.error ? style.error : style.user, style.gold),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.person, color: style.gold),
            const SizedBox(width: 10),
            Flexible(child: text),
          ]),
        ),
      );
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: style.box(m.error ? style.error : style.panel, style.border),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              text,
              if (m.sources > 0)
                Text('${tr('المصادر المرسلة')}: ${m.sources}',
                    style: TextStyle(color: style.gold, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: style.gold, width: 1.5),
          ),
          child: CustomPaint(painter: MosquePainter(style.gold)),
        ),
      ]),
    );
  }

  Widget _roundButton(
          AiStyle style, IconData icon, String tip, VoidCallback? onTap) =>
      IconButton(
        onPressed: onTap,
        tooltip: tip,
        icon: Icon(icon),
        style: IconButton.styleFrom(
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white38,
          side: BorderSide(color: style.border, width: 1.5),
          fixedSize: const Size(48, 48),
        ),
      );

  Widget _header(AiStyle style) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Column(children: [
          Row(children: [
            _roundButton(
                style,
                Icons.arrow_back,
                MaterialLocalizations.of(context).backButtonTooltip,
                () => Navigator.maybePop(context)),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(children: [
                  Text(
                    tr('مساعد الصفا AI'),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 52,
                    height: 40,
                    child: CustomPaint(painter: MosquePainter(style.gold)),
                  ),
                ]),
              ),
            ),
            _roundButton(
                style,
                Icons.delete_outline,
                tr('مسح المحادثة'),
                _sending ? null : () => setState(() => _messages.clear())),
          ]),
          const SizedBox(height: 8),
          Text(
            tr('يُرسل سؤالك إلى خادم ذكاء اصطناعي، وقد يخطئ. راجع أهل العلم.'),
            textAlign: TextAlign.center,
            style: TextStyle(color: style.gold, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Divider(color: style.border)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Transform.rotate(
                angle: 0.785398,
                child: Container(width: 9, height: 9, color: style.gold),
              ),
            ),
            Expanded(child: Divider(color: style.border)),
          ]),
        ]),
      );

  Widget _composer(AiStyle style) {
    OutlineInputBorder outline(double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: style.gold, width: width),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextButton.icon(
          onPressed: _sendExternal,
          style: TextButton.styleFrom(foregroundColor: style.gold),
          icon: const Icon(Icons.verified_user),
          label: Text(tr('أرسل إلى تطبيق ذكاء اصطناعي')),
        ),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _input,
              maxLength: 1000,
              minLines: 1,
              maxLines: 4,
              // يبدأ النص من جانب الحقل لا من وسطه.
              textAlign: TextAlign.start,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              style: const TextStyle(color: Colors.white),
              cursorColor: style.gold,
              decoration: InputDecoration(
                hintText: tr('اسأل عن تفسير أو معنى كلمة...'),
                hintStyle: const TextStyle(color: Colors.white60),
                filled: true,
                fillColor: style.panel,
                counterText: '',
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                enabledBorder: outline(1.2),
                focusedBorder: outline(2),
              ),
            ),
          ),
          const SizedBox(width: 10),
          IconButton(
            onPressed: _sending ? null : _send,
            icon: const Icon(Icons.send),
            style: IconButton.styleFrom(
              backgroundColor: style.gold,
              foregroundColor: style.background,
              disabledBackgroundColor: style.border,
              fixedSize: const Size(54, 54),
            ),
          ),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = AiStyle.of(AppSettings.instance.skin);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: style.background,
        body: SafeArea(
          child: Column(children: [
            _header(style),
            Expanded(
              child: Stack(children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 190,
                  child: IgnorePointer(
                    child: CustomPaint(painter: SkylinePainter(style)),
                  ),
                ),
                ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(14),
                  itemCount: _messages.length + (_sending ? 1 : 0),
                  itemBuilder: (context, i) => i == _messages.length
                      ? TypingBubble(style: style, label: tr('جاري كتابة الرد'))
                      : _bubble(style, _messages[i]),
                ),
              ]),
            ),
            _composer(style),
          ]),
        ),
      ),
    );
  }
}
