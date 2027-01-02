import 'package:al_safa/khatma/khatma_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2027, 1, 1);

  test('reading every daily portion finishes on the last day', () {
    for (final days in [7, 10, 15, 30, 60, 90]) {
      var k = Khatma(days: days, start: start);
      for (var d = 0; d < days; d++) {
        final now = DateTime(2027, 1, 1 + d, 12);
        k = k.withRead(k.target(now), now);
      }
      expect(k.read, mushafPages, reason: '$days');
    }
  });

  test('portion stays fixed during the day and survives a reload', () {
    final now = DateTime(2027, 1, 1, 9);
    var k = Khatma(days: 30, start: start).rolled(now);
    final target = k.target(now);
    k = Khatma.fromJson(k.withRead(5, now).toJson())!;
    expect(k.target(now), target);
  });

  test('broken data is ignored', () {
    expect(Khatma.fromJson(null), isNull);
    expect(Khatma.fromJson({'days': 0, 'read': 1, 'start': 'x'}), isNull);
  });
}
