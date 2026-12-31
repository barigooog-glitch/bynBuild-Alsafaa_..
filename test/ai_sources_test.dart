import 'package:al_safa/ai/ai_sources.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const names = ['الحج', 'الحجرات', 'ق', 'قريش', 'البقرة'];

  test('builds the text for an external app', () {
    expect(externalPrompt('س', const [], instruction: 'ت', heading: 'م'), 'س\n\nت');
    expect(
      externalPrompt('س', const [
        {'source': 'tafsir.json', 'ref': '1:1', 'text': 'نص'}
      ], instruction: 'ت', heading: 'م'),
      'س\n\nت\n\nم\n\n[التفسير الميسر 1:1] نص',
    );
  });

  test('picks the longest surah name', () {
    expect(detectRef('تفسير سورة الحجرات', names).surah, 2);
    expect(detectRef('تفسير سورة الحج', names).surah, 1);
    expect(detectRef('معنى سورة قريش', names).surah, 4);
    expect(detectRef('معنى سورة ق', names).surah, 3);
    expect(detectRef('ما هو الوضوء', names).surah, null);
  });

  test('a word that merely starts like a surah name is ignored', () {
    expect(detectRef('ما أفضل سورة قصيرة؟', names).surah, null);
  });

  test('reads Latin and Arabic-Indic ayah numbers', () {
    expect(detectRef('سورة البقرة الآية 255', names).ayah, 255);
    expect(detectRef('سورة البقرة آية ٢٥٥', names).ayah, 255);
    expect(detectRef('سورة البقرة', names).ayah, null);
  });
}
