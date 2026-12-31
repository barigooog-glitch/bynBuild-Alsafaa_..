import 'package:al_safa/world/world_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('noon falls on the requested local date, including far zones and DST', () {
    for (final (lat, lon, z) in [
      (21.42, 39.83, 'Asia/Riyadh'),
      (-13.83, -171.77, 'Pacific/Apia'),
      (48.85, 2.35, 'Europe/Paris'),
      (21.31, -157.86, 'Pacific/Honolulu'),
    ]) {
      final city = City('x', '', lat, lon, z);
      for (final (m, d) in [(1, 1), (3, 28), (10, 31)]) {
        final noon = city.local(city.timesFor(2027, m, d)['الظهر']!);
        expect((noon.month, noon.day), (m, d), reason: z);
      }
    }
  });
}
