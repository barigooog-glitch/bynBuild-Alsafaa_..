/// مناسبات وتذكيرات محسوبة من التقويم الهجري الحسابي. ملف Dart خالص.
/// الحساب قد يختلف بيوم أو يومين عن الرؤية الرسمية.
library;

typedef Hijri = ({int year, int month, int day});

/// التاريخ الهجري الحسابي لتاريخ ميلادي ([month] من 1 إلى 12).
Hijri hijriOf(DateTime date) {
  final days = DateTime.utc(date.year, date.month, date.day)
      .difference(DateTime.utc(622, 7, 19))
      .inDays;
  int start(int y) => 354 * (y - 1) + (3 + 11 * y) ~/ 30;
  final year = (30 * days + 10646) ~/ 10631;
  final dayOfYear = days - start(year);
  var month = (dayOfYear / 29.5).floor();
  if (month > 11) month = 11;
  final day = dayOfYear - (29.5 * month).ceil() + 1;
  return (year: year, month: month + 1, day: day);
}

enum EventKind { ramadan, whiteDays, arafah, ashura, occasion, fasting, deed }

class IslamicEvent {
  const IslamicEvent(this.kind, this.text);
  final EventKind kind;
  final String text;
}

DateTime _add(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);

/// عدد الأيام حتى أول يوم (ابتداءً من اليوم) يحقق [test].
int daysUntil(DateTime from, bool Function(Hijri) test) {
  for (var i = 0; i <= 400; i++) {
    if (test(hijriOf(_add(from, i)))) return i;
  }
  throw StateError('no matching Hijri date');
}

/// الأيام التي يحرم صومها: العيدان وأيام التشريق.
bool fastingForbidden(Hijri h) =>
    (h.month == 10 && h.day == 1) ||
    (h.month == 12 && h.day >= 10 && h.day <= 13);

/// الأيام البيض خارج رمضان، ولا يُصام 13 ذو الحجة.
bool isWhiteDay(Hijri h) =>
    h.day >= 13 && h.day <= 15 && h.month != 9 && !fastingForbidden(h);

/// «اليوم» أو «غداً» أو «بعد كذا» بصيغة عربية وإنجليزية وفرنسية.
String when(int days, String lang) {
  final i = lang == 'en' ? 1 : (lang == 'fr' ? 2 : 0);
  if (days == 0) return const ['اليوم', 'today', 'aujourd’hui'][i];
  if (days == 1) return const ['غداً', 'tomorrow', 'demain'][i];
  if (i == 1) return 'in $days days';
  if (i == 2) return 'dans $days jours';
  if (days == 2) return 'بعد يومين';
  final rest = days % 100;
  return 'بعد $days ${rest >= 3 && rest <= 10 ? 'أيام' : 'يوماً'}';
}

List<IslamicEvent> islamicEvents(DateTime now, String lang) {
  final today = DateTime(now.year, now.month, now.day);
  final h = hijriOf(today);
  final list = <IslamicEvent>[];
  String t(String ar, String en, String fr) =>
      lang == 'en' ? en : (lang == 'fr' ? fr : ar);
  void add(EventKind kind, String ar, String en, String fr) =>
      list.add(IslamicEvent(kind, t(ar, en, fr)));
  int until(int month, int day) =>
      daysUntil(today, (x) => x.month == month && x.day == day);

  // رمضان.
  if (h.month == 9) {
    add(EventKind.ramadan, 'رمضان مبارك: اليوم ${h.day} من الشهر الفضيل',
        'Blessed Ramadan: day ${h.day}', 'Ramadan béni : jour ${h.day}');
    if (h.day >= 20) {
      add(
          EventKind.deed,
          'العشر الأواخر: تحرَّ ليلة القدر وأكثر من الدعاء',
          'Last ten nights: seek Laylat al-Qadr',
          'Dix dernières nuits : cherchez Laylat al-Qadr');
    }
  } else {
    final n = until(9, 1);
    add(EventKind.ramadan, 'رمضان ${when(n, lang)}',
        'Ramadan ${when(n, lang)}', 'Ramadan ${when(n, lang)}');
  }

  // الأيام البيض.
  if (isWhiteDay(h)) {
    add(
        EventKind.whiteDays,
        'اليوم ${h.day} من الأيام البيض: يُستحب صيامه',
        'White day ${h.day}: fasting is recommended',
        'Jour blanc ${h.day} : jeûne recommandé');
  } else {
    final n = daysUntil(today, isWhiteDay);
    final first = hijriOf(_add(today, n));
    final days = first.month == 12 ? '14، 15' : '13، 14، 15';
    add(
        EventKind.whiteDays,
        'الأيام البيض ($days) ${when(n, lang)}',
        'White days (${days.replaceAll('،', ',')}) ${when(n, lang)}',
        'Jours blancs (${days.replaceAll('،', ',')}) ${when(n, lang)}');
  }

  // عرفة وعاشوراء.
  final arafah = until(12, 9);
  add(
      EventKind.arafah,
      'يوم عرفة ${when(arafah, lang)}: صيامه لغير الحاج',
      'Day of Arafah ${when(arafah, lang)}: fast if not on Hajj',
      'Jour d’Arafat ${when(arafah, lang)} : jeûne hors Hajj');
  final ashura = until(1, 10);
  add(
      EventKind.ashura,
      'عاشوراء ${when(ashura, lang)}: صُم التاسع والعاشر',
      'Ashura ${when(ashura, lang)}: fast the 9th and 10th',
      'Achoura ${when(ashura, lang)} : jeûnez le 9 et le 10');

  // أقرب مناسبة من التقويم الهجري.
  const occasions = [
    (1, 1, 'رأس السنة الهجرية', 'Islamic New Year', 'Nouvel An hégirien'),
    (3, 12, 'المولد النبوي الشريف', 'Mawlid an-Nabawi', 'Mawlid an-Nabawi'),
    (7, 27, 'ذكرى الإسراء والمعراج', 'Isra and Mi’raj', 'Isra et Mi’raj'),
    (10, 1, 'عيد الفطر', 'Eid al-Fitr', 'Aïd al-Fitr'),
    (12, 1, 'عشر ذي الحجة', 'Ten days of Dhul-Hijjah', 'Dix jours de Dhoul-Hijja'),
    (12, 10, 'عيد الأضحى', 'Eid al-Adha', 'Aïd al-Adha'),
  ];
  var best = occasions.first;
  var bestDays = 401;
  for (final o in occasions) {
    final n = until(o.$1, o.$2);
    if (n < bestDays) {
      best = o;
      bestDays = n;
    }
  }
  add(EventKind.occasion, '${best.$3} ${when(bestDays, lang)}',
      '${best.$4} ${when(bestDays, lang)}', '${best.$5} ${when(bestDays, lang)}');

  // تذكيرات الصيام والأعمال المستحبة.
  for (var d = 0; d <= 1; d++) {
    final date = _add(today, d);
    final x = hijriOf(date);
    final monday = date.weekday == DateTime.monday;
    if ((monday || date.weekday == DateTime.thursday) &&
        x.month != 9 &&
        !fastingForbidden(x)) {
      add(
          EventKind.fasting,
          'صيام ${monday ? 'الإثنين' : 'الخميس'} سُنّة: ${when(d, lang)}',
          '${monday ? 'Monday' : 'Thursday'} sunnah fast: ${when(d, lang)}',
          'Jeûne du ${monday ? 'lundi' : 'jeudi'} : ${when(d, lang)}');
      break;
    }
  }
  if (h.month == 10 && h.day >= 2) {
    add(EventKind.fasting, 'لا تنسَ صيام ستٍّ من شوال',
        'Remember the six fasts of Shawwal', 'Pensez aux six jours de Chawwal');
  }
  if (h.month == 12 && h.day <= 9) {
    add(EventKind.deed, 'عشر ذي الحجة: أكثر من الذكر والتكبير والصدقة',
        'Dhul-Hijjah: increase dhikr, takbir and charity',
        'Dhoul-Hijja : multipliez dhikr, takbir et aumône');
  }
  if (h.month == 12 && h.day >= 10 && h.day <= 13) {
    add(EventKind.deed, 'أيام العيد والتشريق: أيام أكل وشرب وذكر لله',
        'Eid and Tashreeq: days of food, drink and dhikr',
        'Aïd et Tachriq : jours de repas et de dhikr');
  }
  if (today.weekday == DateTime.friday) {
    add(EventKind.deed, 'جمعة مباركة: سورة الكهف والصلاة على النبي ﷺ',
        'Friday: read Al-Kahf and send salawat',
        'Vendredi : lisez Al-Kahf et priez sur le Prophète ﷺ');
  }
  const deeds = [
    ('حافظ على أذكار الصباح والمساء', 'Keep your morning and evening adhkar',
        'Gardez les adhkar du matin et du soir'),
    ('صلاة الضحى صدقة عن مفاصل الجسد', 'Pray Duha: a charity for your joints',
        'Priez Doha : une aumône pour vos articulations'),
    ('وِردك من القرآن ولو صفحة', 'Read your Quran portion, even one page',
        'Lisez votre part du Coran, même une page'),
    ('صِل رحمك ولو بمكالمة', 'Keep family ties, even with a call',
        'Entretenez les liens familiaux, même par un appel'),
  ];
  final deed = deeds[today.difference(DateTime(today.year)).inDays % deeds.length];
  add(EventKind.deed, deed.$1, deed.$2, deed.$3);
  return list;
}
