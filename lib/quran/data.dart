import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Ayah {
  Ayah(this.index, List<dynamic> r)
      : surah = r[0] as int,
        number = r[1] as int,
        page = r[2] as int,
        juz = r[3] as int,
        text = r[4] as String,
        plain = r[5] as String;
  final int index, surah, number, page, juz;
  final String text, plain;
}

/// تطبيع الإملاء العربي لأغراض البحث فقط.
String normalize(String s) => s
    .replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .trim();

class Quran {
  Quran._(this.names, this.hizb, this.ayat);
  final List<String> names;
  final List<int> hizb;
  final List<Ayah> ayat;

  static Quran parse(String source) {
    final m = jsonDecode(source) as Map<String, dynamic>;
    final v = m['v'] as List;
    return Quran._(
      List<String>.from(m['names'] as List),
      List<int>.from(m['hizb'] as List),
      [for (var i = 0; i < v.length; i++) Ayah(i, v[i] as List)],
    );
  }

  static Future<Quran>? _future;
  static Future<Quran> load() => _future ??= rootBundle
      .loadString('assets/quran/mushaf.json')
      .then((s) => compute(parse, s));

  List<Ayah> page(int p) => ayat.where((a) => a.page == p).toList();
  Ayah? find(int surah, int number) {
    for (final a in ayat) {
      if (a.surah == surah && a.number == number) return a;
    }
    return null;
  }

  int count(int surah) => ayat.where((a) => a.surah == surah).length;
}

Future<List<String>>? _tafsir;
Future<List<String>> loadTafsir() => _tafsir ??= rootBundle
    .loadString('assets/quran/tafsir.json')
    .then((s) => List<String>.from(jsonDecode(s) as List));

Future<Map<String, dynamic>>? _gharib;
Future<Map<String, dynamic>> loadGharib() => _gharib ??= rootBundle
    .loadString('assets/quran/gharib.json')
    .then((s) => jsonDecode(s) as Map<String, dynamic>);

/// ترجمات معاني القرآن المتوفرة: رمز اللغة واسم المترجم.
const translators = {
  'en': 'English — Saheeh International',
  'fr': 'Français — Muhammad Hamidullah',
  'tr': 'Türkçe — Diyanet İşleri',
  'es': 'Español — Muhammad Isa García',
  'ja': '日本語 — 三田了一',
};

final _translations = <String, Future<List<String>>>{};
Future<List<String>> loadTranslation(String code) =>
    _translations[code] ??= rootBundle
        .loadString('assets/quran/translations/$code.json')
        .then((s) => List<String>.from(jsonDecode(s) as List));

/// آخر موضع، المفضلة، العلامات، حجم الخط والقارئ.
class QuranStore {
  QuranStore(this.p);
  final SharedPreferences p;
  static Future<QuranStore> open() async =>
      QuranStore(await SharedPreferences.getInstance());

  int get lastPage => p.getInt('q_page') ?? 1;
  set lastPage(int v) => p.setInt('q_page', v);
  double get size => p.getDouble('q_size') ?? 26;
  set size(double v) => p.setDouble('q_size', v);
  String get reciter => p.getString('q_reciter') ?? 'Alafasy_128kbps';
  set reciter(String v) => p.setString('q_reciter', v);

  /// رمز الترجمة المختارة، و'' لإخفائها. قبل الاختيار تتبع لغة الواجهة.
  String translation(String uiLanguage) {
    final code = p.getString('q_translation') ?? uiLanguage;
    return translators.containsKey(code) ? code : '';
  }

  Future<void> setTranslation(String code) =>
      p.setString('q_translation', code);

  List<int> _list(String k) =>
      (p.getStringList(k) ?? []).map(int.parse).toList()..sort();
  List<int> get favorites => _list('q_fav');
  List<int> get bookmarks => _list('q_marks');

  Future<void> _toggle(String k, int v) {
    final s = _list(k).toSet();
    if (!s.remove(v)) s.add(v);
    return p.setStringList(k, [for (final e in s) '$e']);
  }

  Future<void> toggleFavorite(int ayah) => _toggle('q_fav', ayah);
  Future<void> toggleBookmark(int page) => _toggle('q_marks', page);
}
