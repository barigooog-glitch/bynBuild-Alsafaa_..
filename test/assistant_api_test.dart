import 'package:al_safa/assistant/assistant_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses a full answer', () {
    final a = AssistantAnswer.fromJson({
      'answer': ' جواب ',
      'quran': [
        {'surah': 2, 'ayah': 255},
        {'surah': 'x', 'ayah': 1},
      ],
      'hadith': [
        {'text': 'نص', 'source': 'البخاري', 'number': '1', 'grade': 'صحيح'},
        {'text': ''},
      ],
      'ikhtilaf': true,
      'certainty': 'high',
    });
    expect(a.answer, 'جواب');
    expect(a.quran.single.ayah, 255);
    expect(a.hadith.single.source, 'البخاري');
    expect(a.ikhtilaf, isTrue);
    expect(a.certainty, 'high');
  });

  test('unknown certainty is treated as low', () {
    expect(AssistantAnswer.fromJson({'answer': 'x'}).certainty, 'low');
  });

  test('rejects a reply without an answer', () {
    expect(() => AssistantAnswer.fromJson({}), throwsFormatException);
    expect(() => AssistantAnswer.fromJson([]), throwsFormatException);
  });

  test('requires a https server address', () {
    expect(const AssistantApi('').configured, isFalse);
    expect(const AssistantApi('http://example.com').configured, isFalse);
    expect(const AssistantApi('https://x.workers.dev').configured, isTrue);
  });
}
