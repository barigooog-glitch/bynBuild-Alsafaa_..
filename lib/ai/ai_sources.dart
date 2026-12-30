import '../quran/data.dart';

String _clip(String text, int max) =>
    text.length <= max ? text : '${text.substring(0, max)}…';

/// التفسير والغريب من ملفات التطبيق للآية المذكورة في السياق أو السؤال.
Future<List<Map<String, String>>> findSources(String question,
    {int? surah, int? ayah}) async {
  final quran = await Quran.load();
  final q = normalize(question);
  if (surah == null) {
    for (var i = 0; i < quran.names.length; i++) {
      final name = normalize(quran.names[i]);
      if (q.contains('سوره $name') || q.contains('سورة $name')) {
        surah = i + 1;
        break;
      }
    }
    final number = RegExp(r'[اآ]ي[ةه]\s*(\d+)').firstMatch(q);
    if (number != null) ayah = int.tryParse(number.group(1)!);
  }
  if (surah == null) return const [];

  final tafsir = await loadTafsir();
  final gharib = await loadGharib();
  final result = <Map<String, String>>[];
  for (var i = 0; i < quran.ayat.length && result.length < 4; i++) {
    final a = quran.ayat[i];
    if (a.surah != surah || (ayah != null && a.number != ayah)) continue;
    final ref = '${a.surah}:${a.number}';
    result.add(
        {'source': 'tafsir.json', 'ref': ref, 'text': _clip(tafsir[i], 600)});
    final words = gharib['$i'];
    if (words != null && result.length < 4) {
      result.add(
          {'source': 'gharib.json', 'ref': ref, 'text': _clip('$words', 400)});
    }
  }
  return result;
}
