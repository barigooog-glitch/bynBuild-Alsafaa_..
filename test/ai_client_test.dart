import 'package:al_safa/ai/ai_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads a reply and rejects errors', () {
    expect(parseReply(200, '{"ok":true,"reply":" hi "}'), 'hi');
    expect(() => parseReply(429, 'x'), throwsA(isA<AiException>()));
    expect(() => parseReply(200, '{"ok":false}'), throwsA(isA<AiException>()));
  });
}
