import 'l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:shared_preferences/shared_preferences.dart';

import 'extras.dart';
import 'prayer_calculator.dart';
import 'world/world_model.dart' show syncWorldAlarms;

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

  /// المظهر البني القديم؛ الأزرق هو الأصلي.
  String skin = 'blue'; // blue أو green أو brown
  bool get classic => skin == 'brown';
  bool persistent = true;
  bool silent = true;

  /// اهتزاز لمرة واحدة عند دخول وقت كل صلاة.
  bool vibrate = false;
  double latitude = 36.7538;
  double longitude = 3.0588;
  String city = 'الجزائر العاصمة';
  String? adhanFile;
  String country = 'DZ';
  bool autoLocate = true;
  final Map<String, bool> adhan = {for (final p in prayerNames) p: true};
  final Map<String, int> offsets = {for (final p in prayerNames) p: 0};

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    lang = _prefs.getString('lang') ?? 'ar';
    themeMode = ThemeMode.values[_prefs.getInt('themeMode') ??
        (_prefs.getBool('dark') == true ? 2 : 0)];
    seed = _prefs.getInt('seed') ?? 0xffc98a1b;
    fontScale = _prefs.getDouble('fontScale') ?? 1;
    skin = _prefs.getString('skin') ??
        (_prefs.getBool('classic') == true ? 'brown' : 'blue');
    persistent = _prefs.getBool('persistent') ?? true;
    silent = _prefs.getBool('silent') ?? true;
    vibrate = _prefs.getBool('vibrate') ?? false;
    latitude = _prefs.getDouble('lat') ?? latitude;
    longitude = _prefs.getDouble('lon') ?? longitude;
    city = _prefs.getString('city') ?? city;
    adhanFile = _prefs.getString('adhanFile');
    country = _prefs.getString('country') ?? 'DZ';
    autoLocate = _prefs.getBool('autoLocate') ?? true;
    for (final p in prayerNames) {
      adhan[p] = _prefs.getBool('adhan_$p') ?? true;
      offsets[p] = _prefs.getInt('offset_$p') ?? 0;
    }
  }

  Future<void> save() async {
    notifyListeners();
    await _prefs.setString('lang', lang);
    await _prefs.setInt('themeMode', themeMode.index);
    await _prefs.setInt('seed', seed);
    await _prefs.setDouble('fontScale', fontScale);
    await _prefs.setString('skin', skin);
    await _prefs.setBool('persistent', persistent);
    await _prefs.setBool('silent', silent);
    await _prefs.setBool('vibrate', vibrate);
    await _prefs.setDouble('lat', latitude);
    await _prefs.setDouble('lon', longitude);
    await _prefs.setString('city', city);
    await _prefs.setString('country', country);
    await _prefs.setBool('autoLocate', autoLocate);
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
    skin = 'blue';
    persistent = true;
    silent = true;
    vibrate = false;
    for (final p in prayerNames) {
      adhan[p] = true;
      offsets[p] = 0;
    }
    await save();
    await sync();
  }

  Map<String, DateTime> timesFor(DateTime date) =>
      PrayerCalculator.forDate(latitude, longitude, date,
          offsets: offsets, country: country);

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
    for (var d = -1; d < scheduledDays; d++) {
      final date = DateTime(now.year, now.month, now.day + d);
      for (final entry in timesFor(date).entries) {
        if (entry.value.isAfter(now.subtract(const Duration(hours: 24)))) {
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
      'city': tr(city),
      'lang': lang,
      'dates': {
        for (var d = 0; d < scheduledDays; d++)
          DateFormat('yyyy-MM-dd', 'en')
                  .format(DateTime(now.year, now.month, now.day + d)):
              hijriDate(DateTime(now.year, now.month, now.day + d)),
      },
      'persistent': persistent,
      'silent': silent,
      'vibrate': vibrate,
    });
    await syncWorldAlarms();
  }

  Future<void> pickAdhan() async {
    final name = await nativeChannel.invokeMethod<String>('pickAdhan');
    if (name == null) return;
    adhanFile = name;
    await save();
  }

  /// تحديد تلقائي مرة واحدة فقط عند أول تشغيل، حتى لا تتكرر رسالة تشغيل الموقع.
  /// من يحدّث من نسخة سابقة (له إعدادات محفوظة) لا يُطلب منه من جديد.
  Future<void> locateOnFirstRun() async {
    if (_prefs.getBool('locatedOnce') ?? _prefs.containsKey('lat')) return;
    // تُحفظ العلامة قبل الطلب: الرفض لا يعيد الرسالة في المرة القادمة.
    await _prefs.setBool('locatedOnce', true);
    await locate();
  }

  Future<void> locate() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception(tr('لم يُمنح إذن الموقع'));
    }
    // إذا كان الموقع مغلقاً يعرض أندرويد نافذة تشغيله من هنا.
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 40),
      ),
    );
    latitude = position.latitude;
    longitude = position.longitude;
    autoLocate = true;
    city = 'موقعي الحالي';
    try {
      final place = await nativeChannel.invokeMapMethod<String, Object>(
          'geo', {'lat': latitude, 'lon': longitude, 'lang': lang});
      if (place != null) {
        city = place['name'] as String;
        country = place['code'] as String;
      }
    } on PlatformException {
      // بدون إنترنت قد لا يتوفر اسم البلدية؛ الإحداثيات تكفي للحساب.
    }
    await save();
    await sync();
  }

  /// اختيار يدوي لأي بلدية أو مدينة بالاسم.
  Future<void> search(String query) async {
    final place = await nativeChannel
        .invokeMapMethod<String, Object>('geo', {'q': query, 'lang': lang});
    if (place == null) throw Exception(tr('لم يُعثر على المكان'));
    latitude = place['lat'] as double;
    longitude = place['lon'] as double;
    city = place['name'] as String;
    country = place['code'] as String;
    autoLocate = false;
    await save();
    await sync();
  }
}
