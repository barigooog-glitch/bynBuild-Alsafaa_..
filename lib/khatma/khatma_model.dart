/// منطق الختمة: دوال خالصة ليسهل اختبارها.
const mushafPages = 604;

class Khatma {
  const Khatma({
    required this.days,
    required this.start,
    this.read = 0,
    this.day = '',
    this.dayStart = 0,
  });

  /// مدة الختمة بالأيام.
  final int days;

  /// يوم البدء (بلا وقت).
  final DateTime start;

  /// عدد الصفحات المقروءة من أول المصحف.
  final int read;

  /// اليوم الذي حُسب ورده، وعدد الصفحات المقروءة في أوله.
  final String day;
  final int dayStart;

  static String key(DateTime d) => '${d.year}-${d.month}-${d.day}';

  bool get finished => read >= mushafPages;

  /// رقم اليوم في الخطة بدءاً من 1.
  int dayNumber(DateTime now) =>
      DateTime.utc(now.year, now.month, now.day)
          .difference(DateTime.utc(start.year, start.month, start.day))
          .inDays +
      1;

  /// يثبّت بداية اليوم، فلا يتغير ورد اليوم أثناء القراءة.
  Khatma rolled(DateTime now) => day == key(now)
      ? this
      : Khatma(
          days: days, start: start, read: read, day: key(now), dayStart: read);

  /// آخر صفحة في ورد اليوم. ما فات يُوزَّع على الأيام الباقية.
  int target(DateTime now) {
    final from = rolled(now).dayStart;
    final left = days - dayNumber(now) + 1;
    final remaining = mushafPages - from;
    if (left <= 1) return mushafPages;
    return from + (remaining / left).ceil();
  }

  Khatma withRead(int pages, DateTime now) {
    final base = rolled(now);
    final value = pages.clamp(0, mushafPages);
    return Khatma(
      days: days,
      start: start,
      read: value,
      day: base.day,
      // التصحيح إلى الوراء يعيد حساب الورد.
      dayStart: value < base.dayStart ? value : base.dayStart,
    );
  }

  Map<String, Object> toJson() => {
        'days': days,
        'start': start.toIso8601String(),
        'read': read,
        'day': day,
        'dayStart': dayStart,
      };

  /// يعيد null إذا كانت البيانات تالفة.
  static Khatma? fromJson(Object? json) {
    if (json is! Map) return null;
    final days = json['days'], read = json['read'];
    final start = DateTime.tryParse('${json['start']}');
    if (days is! int || days < 1 || read is! int || start == null) return null;
    final dayStart = json['dayStart'];
    return Khatma(
      days: days,
      start: start,
      read: read.clamp(0, mushafPages),
      day: '${json['day'] ?? ''}',
      dayStart: dayStart is int ? dayStart.clamp(0, mushafPages) : 0,
    );
  }
}
