import 'package:al_safa/library/content.dart';
import 'package:al_safa/worship/worship_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses hadiths and skips empty ones', () {
    final list = parseHadiths(
        '{"hadiths":[{"hadithnumber":1,"text":"إِنَّمَا"},{"hadithnumber":2,"text":""}]}',
        'b');
    expect(list.single.title, 'b - 1');
    expect(searchEntries(list, 'انما'), hasLength(1));
  });

  test('worship log survives encoding and bad data', () {
    final day = DateTime(2026, 12, 30);
    final log = WorshipLog()..toggle(day, 'الفجر');
    expect(WorshipLog.decode(log.encode()).done(day, 'الفجر'), isTrue);
    log.toggle(day, 'الفجر');
    expect(log.count(day), 0);
    expect(WorshipLog.decode('oops').days, isEmpty);
  });
}
