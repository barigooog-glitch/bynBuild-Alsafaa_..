import 'dart:convert';
import 'dart:io';

import 'package:al_safa/l10n_adhkar.dart';
import 'package:al_safa/l10n_es.dart';
import 'package:al_safa/l10n_ja.dart';
import 'package:al_safa/l10n_tr.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every adhkar category has English and French titles', () {
    final data = jsonDecode(
        File('assets/data/adhkar.json').readAsStringSync()) as List;
    for (final c in data) {
      final row = adhkarTitles[(c as Map)['category']];
      expect(row, isNotNull, reason: '${c['category']}');
      expect(row!.length, 2);
    }
  });

  test('Turkish, Spanish and Japanese cover the same keys', () {
    expect(esStrings.keys.toSet(), trStrings.keys.toSet());
    expect(jaStrings.keys.toSet(), trStrings.keys.toSet());
    expect(trStrings.keys, containsAll(adhkarTitles.keys));
    for (final map in [trStrings, esStrings, jaStrings]) {
      for (final e in map.entries) {
        expect('{}'.allMatches(e.value).length, '{}'.allMatches(e.key).length,
            reason: e.key);
      }
    }
  });

  test('every Quran translation has one line per verse', () {
    for (final code in ['en', 'fr', 'tr', 'es', 'ja']) {
      final lines = jsonDecode(
          File('assets/quran/translations/$code.json').readAsStringSync()) as List;
      expect(lines.length, 6236, reason: code);
      expect(lines.any((l) => (l as String).isEmpty), isFalse, reason: code);
    }
  });
}
