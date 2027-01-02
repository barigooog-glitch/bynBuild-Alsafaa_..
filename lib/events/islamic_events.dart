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

/// «اليوم» أو «غداً» أو «بعد كذا» بلغة الواجهة.
String when(int days, String lang) {
  final words = const {
        'en': ['today', 'tomorrow'],
        'fr': ['aujourd’hui', 'demain'],
        'tr': ['bugün', 'yarın'],
        'es': ['hoy', 'mañana'],
        'ja': ['今日', '明日'],
      }[lang] ??
      const ['اليوم', 'غداً'];
  if (days == 0) return words[0];
  if (days == 1) return words[1];
  switch (lang) {
    case 'en':
      return 'in $days days';
    case 'fr':
      return 'dans $days jours';
    case 'tr':
      return '$days gün sonra';
    case 'es':
      return 'en $days días';
    case 'ja':
      return '$days日後';
  }
  if (days == 2) return 'بعد يومين';
  final rest = days % 100;
  return 'بعد $days ${rest >= 3 && rest <= 10 ? 'أيام' : 'يوماً'}';
}

List<IslamicEvent> islamicEvents(DateTime now, String lang) {
  final today = DateTime(now.year, now.month, now.day);
  final h = hijriOf(today);
  final list = <IslamicEvent>[];
  String t(String ar, String en, String fr, String tr, String es, String ja) =>
      switch (lang) {
        'en' => en,
        'fr' => fr,
        'tr' => tr,
        'es' => es,
        'ja' => ja,
        _ => ar,
      };
  void add(EventKind kind, String ar, String en, String fr, String tr,
          String es, String ja) =>
      list.add(IslamicEvent(kind, t(ar, en, fr, tr, es, ja)));
  int until(int month, int day) =>
      daysUntil(today, (x) => x.month == month && x.day == day);

  // رمضان.
  if (h.month == 9) {
    add(EventKind.ramadan, 'رمضان مبارك: اليوم ${h.day} من الشهر الفضيل',
        'Blessed Ramadan: day ${h.day}', 'Ramadan béni : jour ${h.day}',
        'Hayırlı Ramazanlar: ${h.day}. gün',
        'Ramadán bendito: día ${h.day}', 'ラマダーン${h.day}日目');
    if (h.day >= 20) {
      add(
          EventKind.deed,
          'العشر الأواخر: تحرَّ ليلة القدر وأكثر من الدعاء',
          'Last ten nights: seek Laylat al-Qadr',
          'Dix dernières nuits : cherchez Laylat al-Qadr',
          'Son on gece: Kadir Gecesi’ni arayın',
          'Últimas diez noches: busca Laylat al-Qadr',
          '最後の10夜：ライラトゥ・ル＝カドルを求めましょう');
    }
  } else {
    final n = until(9, 1);
    add(EventKind.ramadan, 'رمضان ${when(n, lang)}',
        'Ramadan ${when(n, lang)}', 'Ramadan ${when(n, lang)}',
        'Ramazan ${when(n, lang)}', 'Ramadán ${when(n, lang)}',
        'ラマダーンは${when(n, lang)}');
  }

  // الأيام البيض.
  if (isWhiteDay(h)) {
    add(
        EventKind.whiteDays,
        'اليوم ${h.day} من الأيام البيض: يُستحب صيامه',
        'White day ${h.day}: fasting is recommended',
        'Jour blanc ${h.day} : jeûne recommandé',
        'Eyyâm-ı bîz ${h.day}: oruç tutmak müstehaptır',
        'Día blanco ${h.day}: se recomienda ayunar',
        '白い日（${h.day}日）：断食が推奨されます');
  } else {
    final n = daysUntil(today, isWhiteDay);
    final first = hijriOf(_add(today, n));
    final days = first.month == 12 ? '14، 15' : '13، 14، 15';
    add(
        EventKind.whiteDays,
        'الأيام البيض ($days) ${when(n, lang)}',
        'White days (${days.replaceAll('،', ',')}) ${when(n, lang)}',
        'Jours blancs (${days.replaceAll('،', ',')}) ${when(n, lang)}',
        'Eyyâm-ı bîz (${days.replaceAll('،', ',')}) ${when(n, lang)}',
        'Días blancos (${days.replaceAll('،', ',')}) ${when(n, lang)}',
        '白い日（${days.replaceAll('، ', '・')}日）は${when(n, lang)}');
  }

  // عرفة وعاشوراء.
  final arafah = until(12, 9);
  add(
      EventKind.arafah,
      'يوم عرفة ${when(arafah, lang)}: صيامه لغير الحاج',
      'Day of Arafah ${when(arafah, lang)}: fast if not on Hajj',
      'Jour d’Arafat ${when(arafah, lang)} : jeûne hors Hajj',
      'Arefe ${when(arafah, lang)}: hacda olmayanlar oruç tutar',
      'Día de Arafat ${when(arafah, lang)}: ayuna si no estás en el Hayy',
      'アラファの日は${when(arafah, lang)}：巡礼中でなければ断食を');
  final ashura = until(1, 10);
  add(
      EventKind.ashura,
      'عاشوراء ${when(ashura, lang)}: صُم التاسع والعاشر',
      'Ashura ${when(ashura, lang)}: fast the 9th and 10th',
      'Achoura ${when(ashura, lang)} : jeûnez le 9 et le 10',
      'Aşure ${when(ashura, lang)}: 9 ve 10. günleri oruç tutun',
      'Ashura ${when(ashura, lang)}: ayuna el 9 y el 10',
      'アーシューラーは${when(ashura, lang)}：9日と10日に断食を');

  // أقرب مناسبة من التقويم الهجري.
  const occasions = [
    (1, 1, 'رأس السنة الهجرية', 'Islamic New Year', 'Nouvel An hégirien', 'Hicri Yılbaşı', 'Año Nuevo islámico', 'ヒジュラ暦の新年'),
    (3, 12, 'المولد النبوي الشريف', 'Mawlid an-Nabawi', 'Mawlid an-Nabawi', 'Mevlid Kandili', 'Mawlid an-Nabawi', '預言者生誕祭'),
    (7, 27, 'ذكرى الإسراء والمعراج', 'Isra and Mi’raj', 'Isra et Mi’raj', 'İsra ve Miraç', 'Isra y Miray', 'イスラーとミウラージュ'),
    (10, 1, 'عيد الفطر', 'Eid al-Fitr', 'Aïd al-Fitr', 'Ramazan Bayramı', 'Eid al-Fitr', 'イード・アル＝フィトル'),
    (12, 1, 'عشر ذي الحجة', 'Ten days of Dhul-Hijjah', 'Dix jours de Dhoul-Hijja', 'Zilhicce’nin ilk on günü', 'Diez días de Dhul Hiyya', 'ズー・アル＝ヒッジャの10日間'),
    (12, 10, 'عيد الأضحى', 'Eid al-Adha', 'Aïd al-Adha', 'Kurban Bayramı', 'Eid al-Adha', 'イード・アル＝アドハー'),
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
      '${best.$4} ${when(bestDays, lang)}', '${best.$5} ${when(bestDays, lang)}',
      '${best.$6} ${when(bestDays, lang)}', '${best.$7} ${when(bestDays, lang)}',
      '${best.$8}：${when(bestDays, lang)}');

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
          'Jeûne du ${monday ? 'lundi' : 'jeudi'} : ${when(d, lang)}',
          '${monday ? 'Pazartesi' : 'Perşembe'} sünnet orucu: ${when(d, lang)}',
          'Ayuno sunna del ${monday ? 'lunes' : 'jueves'}: ${when(d, lang)}',
          '${monday ? '月' : '木'}曜日のスンナ断食：${when(d, lang)}');
      break;
    }
  }
  if (h.month == 10 && h.day >= 2) {
    add(EventKind.fasting, 'لا تنسَ صيام ستٍّ من شوال',
        'Remember the six fasts of Shawwal', 'Pensez aux six jours de Chawwal',
        'Şevval’in altı orucunu unutmayın',
        'Recuerda los seis ayunos de Shawwal', 'シャウワール月の6日間の断食を忘れずに');
  }
  if (h.month == 12 && h.day <= 9) {
    add(EventKind.deed, 'عشر ذي الحجة: أكثر من الذكر والتكبير والصدقة',
        'Dhul-Hijjah: increase dhikr, takbir and charity',
        'Dhoul-Hijja : multipliez dhikr, takbir et aumône',
        'Zilhicce: zikir, tekbir ve sadakayı artırın',
        'Dhul Hiyya: aumenta el dhikr, el takbir y la caridad',
        'ズー・アル＝ヒッジャ：念唱・タクビール・喜捨を増やしましょう');
  }
  if (h.month == 12 && h.day >= 10 && h.day <= 13) {
    add(EventKind.deed, 'أيام العيد والتشريق: أيام أكل وشرب وذكر لله',
        'Eid and Tashreeq: days of food, drink and dhikr',
        'Aïd et Tachriq : jours de repas et de dhikr',
        'Bayram ve teşrik günleri: yeme, içme ve zikir günleri',
        'Eid y Tashriq: días de comida, bebida y dhikr',
        'イードとタシュリークの日々：飲食とアッラーを念じる日');
  }
  if (today.weekday == DateTime.friday) {
    add(EventKind.deed, 'جمعة مباركة: سورة الكهف والصلاة على النبي ﷺ',
        'Friday: read Al-Kahf and send salawat',
        'Vendredi : lisez Al-Kahf et priez sur le Prophète ﷺ',
        'Hayırlı cumalar: Kehf Suresi ve Peygamber’e ﷺ salavat',
        'Viernes: lee Al-Kahf y bendice al Profeta ﷺ',
        '金曜日：洞窟章を読み、預言者ﷺを祝福しましょう');
  }
  const deeds = [
    ('حافظ على أذكار الصباح والمساء', 'Keep your morning and evening adhkar',
        'Gardez les adhkar du matin et du soir',
        'Sabah ve akşam zikirlerini aksatmayın', 'Mantén tus adhkar de la mañana y la tarde', '朝夕の念唱を続けましょう'),
    ('صلاة الضحى صدقة عن مفاصل الجسد', 'Pray Duha: a charity for your joints',
        'Priez Doha : une aumône pour vos articulations',
        'Kuşluk namazı: eklemlerinizin sadakası', 'Reza el Duha: una caridad por tus articulaciones', 'ドゥハーの礼拝は体の関節の喜捨です'),
    ('وِردك من القرآن ولو صفحة', 'Read your Quran portion, even one page',
        'Lisez votre part du Coran, même une page',
        'Kur’an virdinizi okuyun, bir sayfa bile olsa', 'Lee tu porción del Corán, aunque sea una página', '1ページでもクルアーンを読みましょう'),
    ('صِل رحمك ولو بمكالمة', 'Keep family ties, even with a call',
        'Entretenez les liens familiaux, même par un appel',
        'Bir telefonla bile olsa akrabalarınızı arayın', 'Cuida los lazos familiares, aunque sea con una llamada', '電話一本でも親族との絆を保ちましょう'),
  ];
  final deed = deeds[today.difference(DateTime(today.year)).inDays % deeds.length];
  add(EventKind.deed, deed.$1, deed.$2, deed.$3, deed.$4, deed.$5, deed.$6);
  return list;
}
