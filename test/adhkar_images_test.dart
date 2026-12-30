import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every adhkar title has its own image', () {
    final data = jsonDecode(
        File('assets/data/adhkar.json').readAsStringSync()) as List;
    // +1 للتسبيح في أول القائمة
    for (var i = 0; i <= data.length; i++) {
      expect(File('assets/images/adhkar/$i.png').existsSync(), isTrue,
          reason: '$i');
      expect(File('assets/images/adhkar_green/$i.png').existsSync(), isTrue,
          reason: 'green $i');
    }
  });
}
