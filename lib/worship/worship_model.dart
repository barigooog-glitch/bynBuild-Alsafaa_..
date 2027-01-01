import 'dart:convert';

import '../tasbih/tasbih_model.dart' show dayKey;

/// مفتاح سجل العبادات في التخزين.
const worshipLogKey = 'worship_log';

const worships = [
  'الفجر',
  'الظهر',
  'العصر',
  'المغرب',
  'العشاء',
  'ورد القرآن',
  'أذكار الصباح',
  'أذكار المساء',
  'الوتر',
  'الصيام',
  'الصدقة',
];

class WorshipLog {
  final Map<String, Set<String>> days = {};

  bool done(DateTime day, String item) =>
      days[dayKey(day)]?.contains(item) ?? false;

  int count(DateTime day) => days[dayKey(day)]?.length ?? 0;

  void toggle(DateTime day, String item) {
    final set = days.putIfAbsent(dayKey(day), () => <String>{});
    if (!set.remove(item)) set.add(item);
    if (set.isEmpty) days.remove(dayKey(day));
  }

  String encode() =>
      jsonEncode({for (final d in days.entries) d.key: d.value.toList()});

  /// بيانات مفقودة أو تالفة تعطي سجلاً فارغاً.
  static WorshipLog decode(String? source) {
    final log = WorshipLog();
    if (source == null) return log;
    try {
      for (final e in (jsonDecode(source) as Map<String, dynamic>).entries) {
        log.days[e.key] = Set<String>.from(e.value as List);
      }
      return log;
    } catch (_) {
      return WorshipLog();
    }
  }
}
