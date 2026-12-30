import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_settings.dart';
import '../l10n.dart';

/// مشغل التلاوة أسفل المصحف. يحدّث نفسه وحده دون إعادة بناء الصفحات.
class PlayerBar extends StatefulWidget {
  const PlayerBar({
    super.key,
    required this.reciterName,
    required this.surahNames,
    required this.onPlay,
    required this.onReciter,
    required this.onAyah,
  });

  final String reciterName;
  final List<String> surahNames;
  final VoidCallback onPlay;
  final VoidCallback onReciter;

  /// عند انتقال التلاوة إلى آية أخرى.
  final void Function(int surah, int ayah) onAyah;

  @override
  State<PlayerBar> createState() => _PlayerBarState();
}

class _PlayerBarState extends State<PlayerBar> {
  Timer? _timer;
  Map<String, Object?>? _status;
  String _ayah = '';

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _poll() async {
    Map<String, Object?>? status;
    try {
      status = await nativeChannel.invokeMapMethod<String, Object?>(
          'quranStatus');
    } on PlatformException {
      return;
    }
    if (!mounted || (status == null && _status == null)) return;
    setState(() => _status = status);
    if (status == null) {
      _ayah = '';
    } else if (status['whole'] != true) {
      final key = '${status['surah']}:${status['ayah']}';
      if (key != _ayah) {
        _ayah = key;
        widget.onAyah(status['surah'] as int, status['ayah'] as int);
      }
    }
  }

  Future<void> _send(String method, [Map<String, Object>? args]) async {
    await nativeChannel.invokeMethod<void>(method, args);
    await _poll();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final s = _status;
    final active = s != null;
    final whole = s?['whole'] == true;
    final loading = s?['loading'] == true;
    final paused = s?['paused'] == true;
    final duration = s?['duration'] as int? ?? 0;
    final position = s?['position'] as int? ?? 0;
    final title = !active
        ? tr('اضغط للاستماع')
        : '${widget.surahNames[(s['surah'] as int) - 1]}'
            '${whole ? '' : ' - ${tr('الآية {}', s['ayah'])}'}';

    return Material(
      color: colors.surfaceContainerHigh,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          LinearProgressIndicator(
            minHeight: 3,
            value: loading
                ? null
                : (duration > 0 ? (position / duration).clamp(0, 1) : 0),
          ),
          ListTile(
            dense: true,
            onTap: widget.onReciter,
            leading: CircleAvatar(
              backgroundColor: colors.primaryContainer,
              child: Icon(Icons.record_voice_over,
                  color: colors.onPrimaryContainer),
            ),
            title: Text(widget.reciterName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(loading ? tr('جارٍ التحميل…') : title),
            trailing: const Icon(Icons.expand_less),
          ),
          // أزرار الوسائط لا تنعكس في العربية.
          Directionality(
            textDirection: TextDirection.ltr,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    tooltip: tr('إيقاف'),
                    icon: const Icon(Icons.stop_circle_outlined),
                    onPressed: active ? () => _send('quranStop') : null,
                  ),
                  IconButton(
                    tooltip: tr(whole ? 'رجوع 15 ثانية' : 'الآية السابقة'),
                    iconSize: 32,
                    icon: Icon(whole ? Icons.fast_rewind : Icons.skip_previous),
                    onPressed: active
                        ? () => _send('quranSkip', {'direction': -1})
                        : null,
                  ),
                  IconButton.filled(
                    tooltip: tr(active && !paused ? 'إيقاف مؤقت' : 'استماع'),
                    iconSize: 36,
                    icon: Icon(
                        active && !paused ? Icons.pause : Icons.play_arrow),
                    onPressed: () async {
                      if (!active) {
                        widget.onPlay();
                      } else {
                        await _send(paused ? 'quranResume' : 'quranPause');
                      }
                    },
                  ),
                  IconButton(
                    tooltip: tr(whole ? 'تقديم 15 ثانية' : 'الآية التالية'),
                    iconSize: 32,
                    icon: Icon(whole ? Icons.fast_forward : Icons.skip_next),
                    onPressed: active
                        ? () => _send('quranSkip', {'direction': 1})
                        : null,
                  ),
                  // يوازن زر الإيقاف ليبقى زر التشغيل في الوسط.
                  const SizedBox(width: 48),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
