import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every ghazwa chapter has its source text', () {
    final list = jsonDecode(
        File('assets/data/ghazawat.json').readAsStringSync()) as List;
    expect(list.length, 28);
    for (final c in list) {
      expect((c as Map)['text'], isNotEmpty, reason: '${c['title']}');
      expect(c['refs'], contains('ابن هشام'));
    }
  });
}
