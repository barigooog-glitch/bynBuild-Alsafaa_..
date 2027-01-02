import 'package:al_safa/events/islamic_events.dart';
import 'package:flutter_test/flutter_test.dart';

/// أول تاريخ ميلادي من 2027 يوافق الشهر واليوم الهجريين.
DateTime find(int month, int day) {
  final from = DateTime(2027);
  final n = daysUntil(from, (h) => h.month == month && h.day == day);
  return DateTime(from.year, from.month, from.day + n);
}

void main() {
  test('Hijri days advance one at a time', () {
    var previous = hijriOf(DateTime(2026));
    for (var i = 1; i < 3000; i++) {
      final h = hijriOf(DateTime(2026, 1, 1 + i));
      final next = h.day == previous.day + 1 && h.month == previous.month;
      expect(next || (h.day == 1 && previous.day >= 29), isTrue);
      previous = h;
    }
  });

  test('every day of three years gives complete messages', () {
    for (var i = 0; i < 1100; i++) {
      for (final lang in ['ar', 'en', 'fr', 'tr', 'es', 'ja']) {
        final events = islamicEvents(DateTime(2026, 12, 30 + i), lang);
        for (final kind in [
          EventKind.ramadan,
          EventKind.whiteDays,
          EventKind.arafah,
          EventKind.ashura,
          EventKind.occasion,
        ]) {
          expect(events.where((e) => e.kind == kind).length, 1);
        }
      }
    }
  });

  test('no fasting reminders on Eid or on 13 Dhul-Hijjah', () {
    for (final date in [find(10, 1), find(12, 10), find(12, 13)]) {
      expect(fastingForbidden(hijriOf(date)), isTrue);
      expect(isWhiteDay(hijriOf(date)), isFalse);
      // قد يُذكَّر بصيام الغد، لكن ليس بصيام يوم محرّم.
      expect(
          islamicEvents(date, 'ar').any(
              (e) => e.kind == EventKind.fasting && e.text.endsWith('اليوم')),
          isFalse);
    }
  });

  test('countdown reaches today on the day itself', () {
    final arafah = islamicEvents(find(12, 9), 'en')
        .firstWhere((e) => e.kind == EventKind.arafah);
    expect(arafah.text.contains('today'), isTrue);
    expect(when(2, 'ar'), 'بعد يومين');
    expect(when(5, 'ar'), 'بعد 5 أيام');
    expect(when(62, 'ar'), 'بعد 62 يوماً');
    expect(when(3, 'fr'), 'dans 3 jours');
  });
}
