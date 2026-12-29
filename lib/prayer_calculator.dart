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
    final minutes = <double>[
      noon - hourAngle(-18),
      noon,
      noon + hourAngle(asrAltitude),
      noon + hourAngle(-0.833),
      noon + hourAngle(-17),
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
