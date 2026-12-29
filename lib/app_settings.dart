import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:shared_preferences/shared_preferences.dart';

import 'extras.dart';
import 'prayer_calculator.dart';

const nativeChannel = MethodChannel('dz.alsafa.app/background');

/// عدد الأيام المجدولة مسبقاً؛ يتجدد الجدول كلما فُتح التطبيق.
const scheduledDays = 120;

class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final AppSettings instance = AppSettings._();

  late SharedPreferences _prefs;
  ThemeMode themeMode = ThemeMode.system;
  int seed = 0xffc98a1b;
  double fontScale = 1;
  bool persistent = true;
  bool silent = true;
  double latitude = 36.7538;
  double longitude = 3.0588;
  String city = 'الجزائر العاصمة';
  String? adhanFile;
  final Map<String, bool> adhan = {for (final p in prayerNames) p: true};
  final Map<String, int> offsets = {for (final p in prayerNames) p: 0};

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    themeMode = ThemeMode.values[_prefs.getInt('themeMode') ??
        (_prefs.getBool('dark') == true ? 2 : 0)];
    seed = _prefs.getInt('seed') ?? 0xffc98a1b;
    fontScale = _prefs.getDouble('fontScale') ?? 1;
    persistent = _prefs.getBool('persistent') ?? true;
    silent = _prefs.getBool('silent') ?? true;
    latitude = _prefs.getDouble('lat') ?? latitude;
    longitude = _prefs.getDouble('lon') ?? longitude;
    city = _prefs.getString('city') ?? city;
    adhanFile = _prefs.getString('adhanFile');
    for (final p in prayerNames) {
      adhan[p] = _prefs.getBool('adhan_$p') ?? true;
      offsets[p] = _prefs.getInt('offset_$p') ?? 0;
    }
  }

  Future<void> save() async {
    notifyListeners();
    await _prefs.setInt('themeMode', themeMode.index);
    await _prefs.setInt('seed', seed);
    await _prefs.setDouble('fontScale', fontScale);
    await _prefs.setBool('persistent', persistent);
    await _prefs.setBool('silent', silent);
    await _prefs.setDouble('lat', latitude);
    await _prefs.setDouble('lon', longitude);
    await _prefs.setString('city', city);
    final file = adhanFile;
    if (file != null) await _prefs.setString('adhanFile', file);
    for (final p in prayerNames) {
      await _prefs.setBool('adhan_$p', adhan[p]!);
      await _prefs.setInt('offset_$p', offsets[p]!);
    }
  }

  Future<void> reset() async {
    themeMode = ThemeMode.system;
    seed = 0xffc98a1b;
    fontScale = 1;
    persistent = true;
    silent = true;
    for (final p in prayerNames) {
      adhan[p] = true;
      offsets[p] = 0;
    }
    await save();
    await sync();
  }

  Map<String, DateTime> timesFor(DateTime date) =>
      PrayerCalculator.forDate(latitude, longitude, date, offsets: offsets);

  /// أول صلاة بعد [now].
  MapEntry<String, DateTime> nextPrayer(DateTime now) {
    for (var d = 0; d < 3; d++) {
      final date = DateTime(now.year, now.month, now.day + d);
      for (final entry in timesFor(date).entries) {
        if (entry.value.isAfter(now)) return entry;
      }
    }
    return timesFor(now).entries.last;
  }

  /// يرسل الجدول والإعدادات إلى أندرويد، ويشغّل الإشعار الدائم أو يوقفه.
  Future<void> sync() async {
    final now = DateTime.now();
    final alarms = <Map<String, Object>>[];
    for (var d = 0; d < scheduledDays; d++) {
      final date = DateTime(now.year, now.month, now.day + d);
      for (final entry in timesFor(date).entries) {
        if (entry.value.isAfter(now.subtract(const Duration(minutes: 20)))) {
          alarms.add({
            'name': entry.key,
            'time': entry.value.millisecondsSinceEpoch,
            'adhan': adhan[entry.key]!,
          });
        }
      }
    }
    await nativeChannel.invokeMethod<void>('sync', {
      'alarms': alarms,
      'city': city,
      'dates': {
        for (var d = 0; d < scheduledDays; d++)
          DateFormat('yyyy-MM-dd', 'en')
                  .format(DateTime(now.year, now.month, now.day + d)):
              hijriDate(DateTime(now.year, now.month, now.day + d)),
      },
      'persistent': persistent,
      'silent': silent,
    });
  }

  Future<void> pickAdhan() async {
    final name = await nativeChannel.invokeMethod<String>('pickAdhan');
    if (name == null) return;
    adhanFile = name;
    await save();
  }

  Future<void> locate() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception('فعّل خدمة الموقع في الهاتف');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('لم يُمنح إذن الموقع');
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 30),
      ),
    );
    latitude = position.latitude;
    longitude = position.longitude;
    city = 'موقعي الحالي';
    await save();
    await sync();
  }
}
