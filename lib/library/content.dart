import 'dart:convert';

import 'package:flutter/services.dart';

import '../quran/data.dart';

class Entry {
  const Entry(this.section, this.title, this.body);
  final String section, title, body;
}

/// ملفات الأحاديث تُنزَّل وقت البناء (tool/fetch_library.sh).
const hadithBooks = {
  'nawawi': 'الأربعون النووية',
  'qudsi': 'الأحاديث القدسية',
};

/// يقرأ صيغة hadith-api ويتجاهل السجلات الفارغة.
List<Entry> parseHadiths(String source, String book) {
  final data = jsonDecode(source) as Map<String, dynamic>;
  return [
    for (final h in data['hadiths'] as List)
      if ('${(h as Map)['text'] ?? ''}'.trim().isNotEmpty)
        Entry(book, '$book - ${h['hadithnumber']}', '${h['text']}'.trim()),
  ];
}

Future<List<Entry>> loadHadiths(String id) async => parseHadiths(
    await rootBundle.loadString('assets/library/$id.json'), hadithBooks[id]!);

/// قصص الأنبياء من نص المصحف: (الاسم، [(السورة، من، إلى)]).
const prophets = <(String, List<(int, int, int)>)>[
  ('آدم', [(2, 30, 39), (7, 11, 25)]),
  ('إدريس', [(19, 56, 57)]),
  ('نوح', [(11, 25, 49), (71, 1, 28)]),
  ('هود', [(11, 50, 60)]),
  ('صالح', [(11, 61, 68)]),
  ('إبراهيم', [(21, 51, 73), (37, 83, 113)]),
  ('لوط', [(11, 77, 83)]),
  ('إسماعيل', [(2, 125, 129), (37, 100, 111)]),
  ('إسحاق', [(37, 112, 113)]),
  ('يعقوب', [(2, 132, 133), (12, 83, 87)]),
  ('يوسف', [(12, 4, 101)]),
  ('أيوب', [(21, 83, 84), (38, 41, 44)]),
  ('شعيب', [(11, 84, 95)]),
  ('موسى', [(20, 9, 98), (28, 3, 46)]),
  ('هارون', [(20, 29, 36), (20, 90, 94)]),
  ('ذو الكفل', [(21, 85, 86), (38, 48, 48)]),
  ('داود', [(38, 17, 26)]),
  ('سليمان', [(27, 15, 44)]),
  ('إلياس', [(37, 123, 132)]),
  ('اليسع', [(6, 86, 86), (38, 48, 48)]),
  ('يونس', [(37, 139, 148)]),
  ('زكريا', [(19, 2, 11)]),
  ('يحيى', [(19, 12, 15)]),
  ('عيسى', [(3, 45, 59), (19, 16, 36)]),
  ('محمد', [(33, 40, 40), (48, 29, 29)]),
];

List<Entry> prophetEntries(Quran quran) => [
      for (final (name, ranges) in prophets)
        Entry(
          'قصص الأنبياء',
          name,
          [
            for (final (surah, from, to) in ranges)
              '﴿ ${quran.ayat.where((a) => a.surah == surah && a.number >= from && a.number <= to).map((a) => '${a.plain} (${a.number})').join(' ')} ﴾\n[${quran.names[surah - 1]}: $from - $to]',
          ].join('\n\n'),
        ),
    ];

const _s = 'السيرة النبوية';

/// محطات مختصرة؛ التواريخ الميلادية تقريبية.
const seerah = [
  Entry(_s, 'المولد', 'وُلد النبي ﷺ بمكة عام الفيل، نحو سنة 571م.'),
  Entry(_s, 'البعثة', 'نزل عليه الوحي أول مرة في غار حراء وعمره أربعون سنة.'),
  Entry(_s, 'الجهر بالدعوة', 'دعا سرًّا ثم جهر بالدعوة، فلقي هو وأصحابه أذى قريش.'),
  Entry(_s, 'الهجرة إلى الحبشة', 'هاجر جماعة من المسلمين إلى الحبشة في السنة الخامسة من البعثة.'),
  Entry(_s, 'عام الحزن', 'توفيت خديجة رضي الله عنها وتوفي عمه أبو طالب في السنة العاشرة من البعثة.'),
  Entry(_s, 'الإسراء والمعراج', 'أُسري به من المسجد الحرام إلى المسجد الأقصى ثم عُرج به، وفُرضت الصلوات الخمس.'),
  Entry(_s, 'الهجرة إلى المدينة', 'هاجر مع أبي بكر رضي الله عنه سنة 622م، وبها يبدأ التقويم الهجري.'),
  Entry(_s, 'غزوة بدر', 'وقعت في رمضان من السنة الثانية للهجرة، ونصر الله فيها المسلمين.'),
  Entry(_s, 'غزوة أحد', 'وقعت في السنة الثالثة للهجرة.'),
  Entry(_s, 'غزوة الخندق', 'حاصرت الأحزاب المدينة في السنة الخامسة للهجرة ثم انصرفت.'),
  Entry(_s, 'صلح الحديبية', 'عُقد الصلح مع قريش في السنة السادسة للهجرة.'),
  Entry(_s, 'فتح مكة', 'فُتحت مكة في رمضان من السنة الثامنة للهجرة.'),
  Entry(_s, 'غزوة تبوك', 'كانت في السنة التاسعة للهجرة.'),
  Entry(_s, 'حجة الوداع', 'حج النبي ﷺ في السنة العاشرة وخطب الناس خطبة الوداع.'),
  Entry(_s, 'وفاته ﷺ', 'توفي بالمدينة في ربيع الأول من السنة الحادية عشرة للهجرة.'),
];

/// بحث يتجاهل التشكيل واختلاف الهمزات.
List<Entry> searchEntries(Iterable<Entry> all, String query) {
  final q = normalize(query);
  if (q.length < 2) return const [];
  return [
    for (final e in all)
      if (normalize('${e.title} ${e.body}').contains(q)) e,
  ];
}
