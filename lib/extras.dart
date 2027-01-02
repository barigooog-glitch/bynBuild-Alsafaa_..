import 'l10n.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'events/islamic_events.dart';
import 'prayer_calculator.dart';

/// ألوان الوضع الداكن: موحدة لكل المظاهر.
const darkBackground = Color(0xff161a1d);
const darkSurface = Color(0xff232c33);

/// ألوان الواجهة في الوضعين الفاتح والمظلم.
class Look {
  const Look._(this.dark);

  factory Look.of(BuildContext context) =>
      Look._(Theme.of(context).brightness == Brightness.dark);

  final bool dark;

  static bool get classic => AppSettings.instance.classic;
  static bool get green => AppSettings.instance.skin == 'green';

  /// لون التمييز: أزرق في المظهر الأصلي وبني في القديم.
  static Color get brown =>
      Color(classic ? 0xff9a5f2c : (green ? 0xff16804a : 0xff1e6cdb));

  static LinearGradient get gradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: classic
            ? const [Color(0xffa96c35), Color(0xff6b3a17)]
            : green
                ? const [Color(0xff16804a), Color(0xff0d5a33)]
                : const [Color(0xff1e6cdb), Color(0xff1550a8)],
      );

  /// مسار صورة حسب المظهر.
  static String art(String file) =>
      classic
          ? 'assets/images/$file'
          : 'assets/images/${green ? 'green' : 'blue'}/$file';

  /// مجلد أيقونات بلونين: أزرق، أو أخضر في الوضع الأخضر.
  static String folder(String name) =>
      'assets/images/$name${green ? '_green' : ''}';

  Color get background => dark
      ? darkBackground
      : Color(classic ? 0xffead6c2 : (green ? 0xffeaf6ee : 0xffeaf4fb));
  Color get card => dark
      ? darkSurface
      : Color(classic ? 0xfffaeee2 : (green ? 0xfff8fdf9 : 0xfff8fcff));
  Color get ink => Color(classic
      ? (dark ? 0xfffbead8 : 0xff3d210f)
      : green
          ? (dark ? 0xffe4f5ea : 0xff103d27)
          : (dark ? 0xffe6f2fb : 0xff123456));
}

/// ثيم صفحات القرآن: يبقى كما كان مهما تغير مظهر التطبيق.
ThemeData quranTheme(BuildContext context) {
  final brightness = Theme.of(context).brightness;
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
        seedColor: Color(AppSettings.instance.seed), brightness: brightness),
    scaffoldBackgroundColor:
        brightness == Brightness.dark
        ? darkBackground
        : const Color(0xfffff8ea),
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
  final h = hijriOf(date);
  return '${h.day} ${tr(months[h.month - 1])} ${h.year}';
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
                  : Look.green
                      ? const [Color(0xffffffff), Color(0xffd5f2df)]
                      : const [Color(0xffffffff), Color(0xffd5eaf7)]),
          boxShadow: [
            BoxShadow(
                color: Look.classic
                    ? const Color(0x99ffc247)
                    : Look.brown.withValues(alpha: .33),
                blurRadius: 14,
                spreadRadius: 1),
          ],
        ),
        child: ClipOval(child: Center(child: child)),
      );
}
