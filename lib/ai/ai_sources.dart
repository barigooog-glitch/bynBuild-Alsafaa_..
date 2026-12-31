import '../quran/data.dart';

String _clip(String text, int max) =>
    text.length <= max ? text : '${text.substring(0, max)}…';

/// نص يُرسل إلى تطبيق ذكاء اصطناعي خارجي: السؤال ثم التعليمات ثم المصادر.
String externalPrompt(String question, List<Map<String, String>> sources,
    {required String instruction, required String heading}) {
  const titles = {
    'tafsir.json': 'التفسير الميسر',
    'gharib.json': 'غريب القرآن',
  };
  return [
    question,
    instruction,
    if (sources.isNotEmpty) heading,
    for (final s in sources)
      '[${titles[s['source']] ?? s['source']} ${s['ref']}] ${s['text']}',
  ].join('\n\n');
}

/// يحوّل الأرقام العربية (٠-٩ و۰-۹) إلى أرقام لاتينية.
String latinDigits(String s) => s.replaceAllMapped(
    RegExp('[\u0660-\u0669\u06F0-\u06F9]'),
    (m) => '${m[0]!.codeUnitAt(0) & 0xF}');

/// السورة والآية المذكورتان في السؤال. يُقدَّم أطول اسم مطابق،
/// حتى لا تُقرأ «قريش» على أنها «ق» ولا «الحجرات» على أنها «الحج».
({int? surah, int? ayah}) detectRef(String question, List<String> names) {
  final q = latinDigits(normalize(question));
  int? surah;
  var longest = 0;
  for (var i = 0; i < names.length; i++) {
    final name = normalize(names[i]);
    // يجب أن ينتهي الاسم هنا، حتى لا تُقرأ «سورة قصيرة» على أنها سورة ق.
    if (name.length > longest &&
        RegExp('سوره ${RegExp.escape(name)}(?![\u0621-\u064A])').hasMatch(q)) {
      surah = i + 1;
      longest = name.length;
    }
  }
  final number = RegExp(r'[اآ]ي[ةه]\s*(\d+)').firstMatch(q);
  return (
    surah: surah,
    ayah: number == null ? null : int.tryParse(number.group(1)!),
  );
}

/// التفسير والغريب من ملفات التطبيق للآية المذكورة في السياق أو السؤال.
Future<List<Map<String, String>>> findSources(String question,
    {int? surah, int? ayah}) async {
  final quran = await Quran.load();
  if (surah == null) {
    final ref = detectRef(question, quran.names);
    surah = ref.surah;
    ayah = ref.ayah;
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
