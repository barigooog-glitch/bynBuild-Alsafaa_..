import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../app_settings.dart' show nativeChannel;
import '../l10n.dart';
import '../prayer_calculator.dart';

const _key = 'worldCities';
const _alarmDays = 30;

/// طريقة الحساب ← رمز البلد الذي تفهمه [PrayerCalculator].
const methods = {
  'DZ': 'Algeria / MWL (18°, 17°)',
  'EG': 'Egypt (19.5°, 17.5°)',
  'SA': 'Umm al-Qura (18.5°, +90 min)',
  'TN': 'Tunisia (18°, 18°)',
  'US': 'ISNA (15°, 15°)',
};

String w(String ar, String en, String fr) =>
    lang == 'en' ? en : (lang == 'fr' ? fr : ar);

bool _zonesReady = false;
tz.Location zone(String name) {
  if (!_zonesReady) {
    tzdata.initializeTimeZones();
    _zonesReady = true;
  }
  return tz.getLocation(name);
}

class City {
  City(this.name, this.country, this.lat, this.lon, this.zoneName,
      {this.method = 'DZ', this.notify = false, this.adhan = false});

  final String name, country, zoneName;
  final double lat, lon;
  String method;
  bool notify, adhan;

  String get id => '$lat,$lon';

  Map<String, Object> toJson() => {
        'name': name, 'country': country, 'lat': lat, 'lon': lon,
        'zone': zoneName, 'method': method, 'notify': notify, 'adhan': adhan,
      };

  factory City.fromJson(Map<String, dynamic> j) => City(
        j['name'] as String,
        j['country'] as String? ?? '',
        (j['lat'] as num).toDouble(),
        (j['lon'] as num).toDouble(),
        j['zone'] as String,
        method: j['method'] as String? ?? 'DZ',
        notify: j['notify'] as bool? ?? false,
        adhan: j['adhan'] as bool? ?? false,
      );

  tz.TZDateTime local(DateTime instant) =>
      tz.TZDateTime.from(instant, zone(zoneName));

  /// مواقيت يوم بتقويم المدينة نفسها (لا بتقويم الهاتف).
  Map<String, DateTime> timesFor(int year, int month, int day) {
    final wanted = DateTime.utc(year, month, day);
    Map<String, DateTime> calc(DateTime d) =>
        PrayerCalculator.forDate(lat, lon, d, country: method);
    var times = calc(wanted);
    final noon = local(times['الظهر']!);
    final shift = wanted
        .difference(DateTime.utc(noon.year, noon.month, noon.day))
        .inDays;
    if (shift != 0) times = calc(DateTime.utc(year, month, day + shift));
    return times;
  }

  /// كل المواقيت من أمس إلى [days] يوماً، مرتبة.
  List<MapEntry<String, DateTime>> around(DateTime now, [int days = 2]) {
    final today = local(now);
    return [
      for (var d = -1; d <= days; d++)
        ...timesFor(today.year, today.month, today.day + d).entries,
    ]..sort((a, b) => a.value.compareTo(b.value));
  }
}

Future<List<City>> loadCities() async {
  final prefs = await SharedPreferences.getInstance();
  final list = jsonDecode(prefs.getString(_key) ?? '[]') as List;
  return [for (final j in list) City.fromJson(j as Map<String, dynamic>)];
}

Future<void> saveCities(List<City> cities) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
      _key, jsonEncode([for (final c in cities) c.toJson()]));
  await syncWorldAlarms();
}

/// يرسل منبهات المدن المفعّلة إلى أندرويد.
Future<void> syncWorldAlarms() async {
  final prefs = await SharedPreferences.getInstance();
  if (!prefs.containsKey(_key)) return;
  final now = DateTime.now();
  // المدن التي يتطابق وقتها تُدمج في تنبيه واحد.
  final byMinute = <int, (String, List<String>, bool)>{};
  for (final city in (await loadCities()).where((c) => c.notify)) {
    for (final e in city.around(now, _alarmDays)) {
      if (!e.value.isAfter(now)) continue;
      final time = e.value.millisecondsSinceEpoch;
      final old = byMinute[time];
      byMinute[time] = (
        old?.$1 ?? e.key,
        [...?old?.$2, city.name],
        (old?.$3 ?? false) || city.adhan,
      );
    }
  }
  final times = byMinute.keys.toList()..sort();
  await nativeChannel.invokeMethod<void>('syncCities', {
    'alarms': [
      for (final t in times)
        {
          'name': '${byMinute[t]!.$1}|${byMinute[t]!.$2.join('، ')}',
          'time': t,
          'adhan': byMinute[t]!.$3,
        },
    ],
  });
}

/// البحث عن المدن (Open-Meteo)، ويعيد المنطقة الزمنية لكل نتيجة.
Future<List<City>> searchCities(String query) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search',
        {'name': query, 'count': '15', 'language': lang});
    final response = await (await client.getUrl(uri))
        .close()
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw const HttpException('search');
    final body = jsonDecode(await response.transform(utf8.decoder).join())
        as Map<String, dynamic>;
    return [
      for (final r in (body['results'] as List? ?? const []))
        if (r['timezone'] != null)
          City(
            r['name'] as String,
            [r['admin1'], r['country']].whereType<String>().join('، '),
            (r['latitude'] as num).toDouble(),
            (r['longitude'] as num).toDouble(),
            r['timezone'] as String,
            method: const {'EG': 'EG', 'SA': 'SA', 'TN': 'TN', 'US': 'US', 'CA': 'US'}[
                    r['country_code']] ??
                'DZ',
          ),
    ];
  } finally {
    client.close();
  }
}
