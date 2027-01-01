import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';
import 'extras.dart';
import 'l10n.dart';
import 'prayer_calculator.dart';
import 'prayer_icons.dart';
import 'worship/worship_model.dart';

/// مواقيت يوم في قائمة عمودية: تشغيل أذان كل صلاة أو إيقافه، ووضع علامة على
/// الصلاة المؤداة (تُحفظ في «متابعة العبادات»). الشروق للعرض فقط.
class PrayerList extends StatefulWidget {
  const PrayerList({super.key, required this.next});

  /// الصلاة القادمة ووقتها، لتظليل سطرها.
  final MapEntry<String, DateTime> next;

  @override
  State<PrayerList> createState() => _PrayerListState();
}

class _PrayerListState extends State<PrayerList> {
  final settings = AppSettings.instance;
  SharedPreferences? _prefs;

  /// 0 اليوم، 1 غداً، -1 أمس.
  int _offset = 0;

  /// رمز كل سطر ولونه: من الأخضر (الفجر) إلى البنفسجي (العشاء).
  static const _icons = {
    'الفجر': (PrayerGlyph.moon, Color(0xff6fd15a)),
    'الشروق': (PrayerGlyph.sunrise, Color(0xff35c46a)),
    'الظهر': (PrayerGlyph.sun, Color(0xff22c39a)),
    'العصر': (PrayerGlyph.sun, Color(0xff22b3c9)),
    'المغرب': (PrayerGlyph.sunset, Color(0xff3a93e0)),
    'العشاء': (PrayerGlyph.moon, Color(0xff6f84ee)),
  };

  /// لون المظهر المختار، أفتح قليلاً في الوضع الليلي ليبقى واضحاً.
  static Color _accent(Look look) =>
      look.dark ? Color.lerp(Look.brown, Colors.white, .2)! : Look.brown;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _prefs = p);
    });
  }

  WorshipLog get _log => WorshipLog.decode(_prefs?.getString(worshipLogKey));

  Future<void> _mark(DateTime day, String name) async {
    final log = _log..toggle(day, name);
    await _prefs!.setString(worshipLogKey, log.encode());
    if (mounted) setState(() {});
  }

  Future<void> _toggleAdhan(String name) async {
    final messenger = ScaffoldMessenger.of(context);
    final on = !settings.adhan[name]!;
    try {
      settings.adhan[name] = on;
      await settings.save();
      await settings.sync();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(tr(on ? 'فُعّل أذان {}' : 'أُوقف أذان {}', tr(name)))));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(tr('حدث خطأ: {}', e))));
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day + _offset);
    final times = settings.timesFor(day);
    final log = _log;
    final names = [prayerNames.first, 'الشروق', ...prayerNames.skip(1)];

    return Panel(
      padding: const EdgeInsets.all(6),
      child: Column(
        children: [
          _dayBar(look, day),
          for (final name in names)
            _row(look, day, name, times[name] ?? sunrise(settings, day), log),
        ],
      ),
    );
  }

  Widget _dayBar(Look look, DateTime day) {
    final rtl = Directionality.of(context) == TextDirection.rtl;

    // السهم يشير دائماً إلى خارج البطاقة، في العربية وغيرها.
    Widget arrow(String tip, int step) => IconButton(
          tooltip: tr(tip),
          onPressed: () => setState(() => _offset += step),
          style: IconButton.styleFrom(
            fixedSize: const Size(40, 40),
            backgroundColor: look.ink.withValues(alpha: .06),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
          icon: CustomPaint(
            size: const Size(8, 14),
            painter: _Chevron(_accent(look), left: (step < 0) != rtl),
          ),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
      child: Row(
        children: [
          arrow('اليوم السابق', -1),
          Expanded(
            child: InkWell(
              // الضغط على التاريخ يعيد إلى اليوم.
              onTap: () => setState(() => _offset = 0),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  tr('{} هـ', hijriDate(day)),
                  style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: look.ink),
                ),
              ),
            ),
          ),
          arrow('اليوم التالي', 1),
        ],
      ),
    );
  }

  Widget _row(
    Look look,
    DateTime day,
    String name,
    DateTime time,
    WorshipLog log,
  ) {
    final sunriseRow = name == 'الشروق';
    final next = widget.next;
    final highlighted =
        name == next.key && DateUtils.isSameDay(next.value, day);
    // لا يمكن تعليم صلاة يوم لم يأت بعد.
    final canMark = !sunriseRow && _offset <= 0 && _prefs != null;
    final on = !sunriseRow && settings.adhan[name]!;
    final accent = _accent(look);
    final (glyph, color) = _icons[name]!;
    final muted = look.ink.withValues(alpha: .45);
    // «6:29 ص»: الأرقام كبيرة و«ص/م» أصغر.
    final clock = clock12(time, lang).split(' ');

    return Container(
      constraints: const BoxConstraints(minHeight: 66),
      margin: const EdgeInsets.symmetric(vertical: 1),
      padding: const EdgeInsetsDirectional.only(start: 12, end: 2),
      decoration: BoxDecoration(
        color: highlighted ? accent.withValues(alpha: .12) : null,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: highlighted
                ? accent.withValues(alpha: .8)
                : Colors.transparent,
            width: 1.4),
      ),
      child: Row(
        children: [
          // ألوان أغمق قليلاً في الوضع النهاري ليبقى الرمز واضحاً.
          PrayerIcon(glyph,
              color: look.dark
                  ? color
                  : Color.lerp(color, Colors.black, .2)!),
          const SizedBox(width: 12),
          // Expanded يثبت الوقت والمربع في طرف السطر مهما طال الاسم.
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      tr(name),
                      style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: look.ink),
                    ),
                  ),
                ),
                if (sunriseRow)
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(Icons.notifications_off_outlined,
                        size: 23, color: muted),
                  )
                else
                  IconButton(
                    tooltip: tr(on ? 'إيقاف الأذان' : 'تشغيل الأذان'),
                    icon: PrayerIcon(
                        on ? PrayerGlyph.speaker : PrayerGlyph.speakerOff,
                        color: on ? accent : muted,
                        size: 22),
                    onPressed: () => _toggleAdhan(name),
                  ),
              ],
            ),
          ),
          Text.rich(
            TextSpan(
              text: clock.first,
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: look.ink),
              children: [
                TextSpan(
                  text: ' ${clock.last}',
                  style: TextStyle(
                      fontSize: 15,
                      color: look.ink.withValues(alpha: .7)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _check(
            accent,
            name: tr(name),
            done: !sunriseRow && log.done(day, name),
            onTap: canMark ? () => _mark(day, name) : null,
          ),
        ],
      ),
    );
  }

  /// مربع «أديت الصلاة»، بمساحة ضغط 48 نقطة.
  Widget _check(
    Color accent, {
    required String name,
    required bool done,
    required VoidCallback? onTap,
  }) =>
      Semantics(
        label: name,
        checked: done,
        enabled: onTap != null,
        child: InkResponse(
          onTap: onTap,
          radius: 24,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Opacity(
                opacity: onTap == null ? .45 : 1,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: done ? accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: accent, width: 2.4),
                  ),
                  child: done
                      ? const Icon(Icons.check_rounded,
                          size: 20, color: Colors.white)
                      : null,
                ),
              ),
            ),
          ),
        ),
      );
}

class _Chevron extends CustomPainter {
  const _Chevron(this.color, {required this.left});

  final Color color;
  final bool left;

  @override
  void paint(Canvas canvas, Size size) {
    final tip = left ? 0.0 : size.width;
    final tail = size.width - tip;
    canvas.drawPath(
        Path()
          ..moveTo(tail, 0)
          ..lineTo(tip, size.height / 2)
          ..lineTo(tail, size.height),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_Chevron old) => old.color != color || old.left != left;
}
