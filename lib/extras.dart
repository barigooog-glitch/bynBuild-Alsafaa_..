import 'l10n.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'prayer_calculator.dart';

/// ألوان الواجهة في الوضعين الفاتح والمظلم.
class Look {
  const Look._(this.dark);

  factory Look.of(BuildContext context) =>
      Look._(Theme.of(context).brightness == Brightness.dark);

  final bool dark;

  static bool get classic => AppSettings.instance.classic;

  /// لون التمييز: أزرق في المظهر الأصلي وبني في القديم.
  static Color get brown =>
      classic ? const Color(0xff9a5f2c) : const Color(0xff2f7fb0);

  static LinearGradient get gradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: classic
            ? const [Color(0xffa96c35), Color(0xff6b3a17)]
            : const [Color(0xff24688f), Color(0xff143a66)],
      );

  /// مسار صورة حسب المظهر.
  static String art(String file) =>
      classic ? 'assets/images/$file' : 'assets/images/blue/$file';

  Color get background => Color(classic
      ? (dark ? 0xff1b140f : 0xffead6c2)
      : (dark ? 0xff081522 : 0xffeaf4fb));
  Color get card => Color(classic
      ? (dark ? 0xff33261c : 0xfffaeee2)
      : (dark ? 0xff122a44 : 0xfff8fcff));
  Color get ink => Color(classic
      ? (dark ? 0xfffbead8 : 0xff3d210f)
      : (dark ? 0xffe6f2fb : 0xff123456));
}

/// ثيم صفحات القرآن: يبقى كما كان مهما تغير مظهر التطبيق.
ThemeData quranTheme(BuildContext context) {
  final brightness = Theme.of(context).brightness;
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
        seedColor: Color(AppSettings.instance.seed), brightness: brightness),
    scaffoldBackgroundColor:
        brightness == Brightness.dark ? null : const Color(0xfffff8ea),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.onTap,
    this.selected = false,
    this.padding = const EdgeInsets.all(10),
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool selected;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final radius = BorderRadius.circular(18);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          padding: padding,
          decoration: BoxDecoration(
            color: selected ? null : look.card,
            gradient: selected ? Look.gradient : null,
            borderRadius: radius,
            border: Border.all(
                color: Colors.white
                    .withValues(alpha: look.dark && !Look.classic ? .08 : .35)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// الشروق متناظر مع المغرب حول الزوال.
DateTime sunrise(AppSettings s, DateTime date) {
  final t = PrayerCalculator.forDate(s.latitude, s.longitude, date);
  return t['الظهر']!.subtract(t['المغرب']!.difference(t['الظهر']!));
}

/// تقويم هجري حسابي؛ قد يختلف بيوم أو يومين عن الرؤية الرسمية.
String hijriDate(DateTime date) {
  const months = [
    'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى',
    'جمادى الآخرة', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
  ];
  final days = DateTime.utc(date.year, date.month, date.day)
      .difference(DateTime.utc(622, 7, 19))
      .inDays;
  int start(int y) => 354 * (y - 1) + (3 + 11 * y) ~/ 30;
  var year = (30 * days + 10646) ~/ 10631;
  final dayOfYear = days - start(year);
  final month = math.min(11, (dayOfYear / 29.5).floor());
  final day = dayOfYear - (29.5 * month).ceil() + 1;
  return '$day ${tr(months[month])} $year';
}

/// زاوية القبلة بالدرجات من الشمال الحقيقي.
double qiblaBearing(double lat, double lon) {
  const rad = math.pi / 180;
  const kaabaLat = 21.4225 * rad;
  final delta = (39.8262 - lon) * rad;
  final y = math.sin(delta);
  final x = math.cos(lat * rad) * math.tan(kaabaLat) -
      math.sin(lat * rad) * math.cos(delta);
  return (math.atan2(y, x) / rad + 360) % 360;
}


/// توهج ذهبي خفيف لأيقونات الشاشة الرئيسية.
List<Shadow> get iconGlow => Look.classic
    ? const [
        Shadow(color: Color(0xccffc247), blurRadius: 10),
        Shadow(color: Color(0x66ffd978), blurRadius: 20),
      ]
    : const [];

/// حلقة مضيئة تحيط بأيقونة أو صورة في شبكة الأقسام.
class GlowBadge extends StatelessWidget {
  const GlowBadge({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: 56,
        height: 56,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
              colors: Look.classic
                  ? const [Color(0xffffedbd), Color(0xffe0a13a)]
                  : const [Color(0xffffffff), Color(0xffd5eaf7)]),
          boxShadow: [
            BoxShadow(
                color: Color(Look.classic ? 0x99ffc247 : 0x552f7fb0),
                blurRadius: 14,
                spreadRadius: 1),
          ],
        ),
        child: ClipOval(child: Center(child: child)),
      );
}
