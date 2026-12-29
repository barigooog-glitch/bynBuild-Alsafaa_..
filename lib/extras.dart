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

  static const brown = Color(0xff9a5f2c);
  static const gradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xffa96c35), Color(0xff6b3a17)],
  );

  Color get background =>
      dark ? const Color(0xff1b140f) : const Color(0xffead6c2);
  Color get card => dark ? const Color(0xff33261c) : const Color(0xfffaeee2);
  Color get ink => dark ? const Color(0xfffbead8) : const Color(0xff3d210f);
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
            border: Border.all(color: Colors.white.withValues(alpha: .35)),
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
  return '$day ${months[month]} $year';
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

class AdhkarPage extends StatefulWidget {
  const AdhkarPage({super.key});

  @override
  State<AdhkarPage> createState() => _AdhkarPageState();
}

class _AdhkarPageState extends State<AdhkarPage> {
  static const adhkar = [
    ('سبحان الله', 33),
    ('الحمد لله', 33),
    ('الله أكبر', 34),
    ('أستغفر الله', 100),
    ('سبحان الله وبحمده', 100),
  ];
  final counts = List<int>.filled(adhkar.length, 0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الأذكار')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          for (var i = 0; i < adhkar.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                selected: counts[i] >= adhkar[i].$2,
                padding: const EdgeInsets.all(20),
                onTap: () => setState(() {
                  if (counts[i] < adhkar[i].$2) counts[i]++;
                }),
                child: Text(
                  '${adhkar[i].$1}\n${counts[i]} / ${adhkar[i].$2}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: counts[i] >= adhkar[i].$2
                        ? Colors.white
                        : Look.of(context).ink,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
