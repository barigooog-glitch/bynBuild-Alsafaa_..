import 'package:al_safa/prayer_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // الجزائر العاصمة
  const lat = 36.7538;
  const lon = 3.0588;

  test('returns the five prayers in chronological order all year', () {
    for (var day = 1; day <= 365; day++) {
      final times =
          PrayerCalculator.forDate(lat, lon, DateTime(2027, 1, day));
      expect(times.keys.toList(), prayerNames);
      final values = times.values.toList();
      for (var i = 1; i < values.length; i++) {
        expect(values[i].isAfter(values[i - 1]), isTrue, reason: 'day $day');
      }
    }
  });

  test('dhuhr respects the time zone (about 11:50 UTC in Algiers)', () {
    final dhuhr = PrayerCalculator.forDate(
      lat,
      lon,
      DateTime(2026, 12, 29),
    )['الظهر']!
        .toUtc();
    expect(dhuhr.hour, 11);
    expect(dhuhr.minute, inInclusiveRange(46, 54));
  });

  test('applies manual offsets', () {
    final date = DateTime(2026, 6, 1);
    final base = PrayerCalculator.forDate(lat, lon, date);
    final shifted = PrayerCalculator.forDate(
      lat,
      lon,
      date,
      offsets: const {'المغرب': 3},
    );
    expect(
      shifted['المغرب']!.difference(base['المغرب']!),
      const Duration(minutes: 3),
    );
  });

  test('12-hour clock', () {
    expect(clock12(DateTime(2027, 1, 1, 0, 5), 'ar'), '12:05 ص');
    expect(clock12(DateTime(2027, 1, 1, 12, 51), 'ar'), '12:51 م');
    expect(clock12(DateTime(2027, 1, 1, 19, 9), 'en'), '7:09 PM');
    expect(clock12(DateTime(2027, 1, 1, 6, 27), 'fr'), '6:27 AM');
  });
}
