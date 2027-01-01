import 'dart:math' as math;

const prayerNames = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];

/// حساب فلكي محلي: الفجر 18° والعشاء 17° (المعتمد في الجزائر)، والعصر على المثل.
///
/// الحساب يتم بتوقيت UTC ثم يُحوَّل إلى التوقيت المحلي للهاتف.
class PrayerCalculator {
  static Map<String, DateTime> forDate(
    double lat,
    double lon,
    DateTime date, {
    Map<String, int> offsets = const {},
    String country = 'DZ',
  }) {
    final day = DateTime.utc(date.year, date.month, date.day);
    final n = day.difference(DateTime.utc(date.year)).inDays + 1;
    final gamma = 2 * math.pi / 365 * (n - 1);
    final eq = 229.18 *
        (0.000075 +
            0.001868 * math.cos(gamma) -
            0.032077 * math.sin(gamma) -
            0.014615 * math.cos(2 * gamma) -
            0.040849 * math.sin(2 * gamma));
    final decl = 0.006918 -
        0.399912 * math.cos(gamma) +
        0.070257 * math.sin(gamma) -
        0.006758 * math.cos(2 * gamma) +
        0.000907 * math.sin(2 * gamma) -
        0.002697 * math.cos(3 * gamma) +
        0.00148 * math.sin(3 * gamma);
    final latRad = lat * math.pi / 180;
    final noon = 720 - 4 * lon - eq;

    double hourAngle(double altitude) {
      final c = (math.sin(altitude * math.pi / 180) -
              math.sin(latRad) * math.sin(decl)) /
          (math.cos(latRad) * math.cos(decl));
      return math.acos(c.clamp(-1.0, 1.0)) * 180 / math.pi * 4;
    }

    final asrAltitude =
        math.atan(1 / (1 + math.tan((latRad - decl).abs()))) * 180 / math.pi;
    // زوايا الفجر والعشاء حسب البلد؛ الافتراضي 18° و17°.
    final (double fajr, double isha) = switch (country) {
      'TN' => (18, 18),
      'EG' => (19.5, 17.5),
      'SA' => (18.5, 0),
      'US' || 'CA' => (15, 15),
      _ => (18, 17),
    };
    final maghrib = noon + hourAngle(-0.833);
    final minutes = <double>[
      noon - hourAngle(-fajr),
      noon,
      noon + hourAngle(asrAltitude),
      maghrib,
      country == 'SA' ? maghrib + 90 : noon + hourAngle(-isha),
    ];

    return {
      for (var i = 0; i < prayerNames.length; i++)
        prayerNames[i]: day
            .add(Duration(
              minutes: minutes[i].round() + (offsets[prayerNames[i]] ?? 0),
            ))
            .toLocal(),
    };
  }
}

/// الوقت بنظام 12 ساعة مع «ص» أو «م».
String clock12(DateTime t, String lang) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final half = lang == 'ar' ? (t.hour < 12 ? 'ص' : 'م') : (t.hour < 12 ? 'AM' : 'PM');
  return '$hour:${t.minute.toString().padLeft(2, '0')} $half';
}
