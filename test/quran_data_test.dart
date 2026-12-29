import 'dart:convert';
import 'dart:io';

import 'package:al_safa/quran/data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the mushaf is complete and ordered', () {
    final q = Quran.parse(
        File('assets/quran/mushaf.json').readAsStringSync());
    expect(q.ayat.length, 6236);
    expect(q.names.length, 114);
    expect(q.hizb.length, 60);
    expect({for (final a in q.ayat) a.page}.length, 604);
    expect({for (final a in q.ayat) a.juz}.length, 30);
    for (var i = 1; i < q.ayat.length; i++) {
      final a = q.ayat[i - 1], b = q.ayat[i];
      expect(
          b.surah == a.surah
              ? b.number == a.number + 1
              : b.surah == a.surah + 1 && b.number == 1,
          isTrue);
      expect(b.page >= a.page, isTrue);
    }
    final tafsir = jsonDecode(
        File('assets/quran/tafsir.json').readAsStringSync()) as List;
    expect(tafsir.length, 6236);
  });
}
