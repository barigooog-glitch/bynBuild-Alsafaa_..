import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';
import 'extras.dart';
import 'l10n.dart';
import 'prayer_calculator.dart';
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

  static const _icons = {
    'الفجر': Icons.nights_stay_rounded,
    'الشروق': Icons.wb_twilight_rounded,
    'الظهر': Icons.light_mode_rounded,
    'العصر': Icons.wb_sunny_rounded,
    'المغرب': Icons.brightness_4_rounded,
    'العشاء': Icons.bedtime_rounded,
  };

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
    Widget arrow(IconData icon, String tip, int step) => IconButton(
          tooltip: tr(tip),
          color: Look.brown,
          iconSize: 18,
          icon: Icon(icon),
          onPressed: () => setState(() => _offset += step),
        );

    return Row(
      children: [
        arrow(Icons.arrow_back_ios_new, 'اليوم السابق', -1),
        Expanded(
          child: InkWell(
            // الضغط على التاريخ يعيد إلى اليوم.
            onTap: () => setState(() => _offset = 0),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                hijriDate(day),
                style: TextStyle(fontWeight: FontWeight.bold, color: look.ink),
              ),
            ),
          ),
        ),
        arrow(Icons.arrow_forward_ios, 'اليوم التالي', 1),
      ],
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
    final highlighted = name == next.key &&
        DateUtils.isSameDay(next.value, day);
    // لا يمكن تعليم صلاة يوم لم يأت بعد.
    final canMark = !sunriseRow && _offset <= 0 && _prefs != null;
    final on = !sunriseRow && settings.adhan[name]!;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsetsDirectional.only(start: 10),
      decoration: BoxDecoration(
        color: highlighted ? Look.brown.withValues(alpha: .14) : null,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: highlighted ? Look.brown : Colors.transparent, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(_icons[name], color: Look.brown, size: 26, shadows: iconGlow),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              tr(name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: look.ink),
            ),
          ),
          if (sunriseRow)
            SizedBox(
              width: 48,
              height: 48,
              child: Icon(Icons.notifications_off,
                  size: 20, color: look.ink.withValues(alpha: .35)),
            )
          else
            IconButton(
              tooltip: tr(on ? 'إيقاف الأذان' : 'تشغيل الأذان'),
              color: on ? Look.brown : look.ink.withValues(alpha: .4),
              iconSize: 22,
              icon: Icon(on ? Icons.volume_up_rounded : Icons.volume_off_rounded),
              onPressed: () => _toggleAdhan(name),
            ),
          const Spacer(),
          Text(
            clock12(time, lang),
            style: TextStyle(fontSize: 16, color: look.ink),
          ),
          Checkbox(
            value: !sunriseRow && log.done(day, name),
            activeColor: Look.brown,
            semanticLabel: tr(name),
            onChanged: canMark ? (_) => _mark(day, name) : null,
          ),
        ],
      ),
    );
  }
}
