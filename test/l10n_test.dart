import 'dart:convert';
import 'dart:io';

import 'package:al_safa/l10n_adhkar.dart';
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
}
