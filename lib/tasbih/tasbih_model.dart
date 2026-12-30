import 'dart:convert';

/// ذكر مع هدفه؛ الهدف 0 يعني عدّاً مفتوحاً.
class Dhikr {
  const Dhikr(this.text, this.target);
  final String text;
  final int target;
}

const builtInDhikr = [
  Dhikr('سبحان الله', 33),
  Dhikr('الحمد لله', 33),
  Dhikr('الله أكبر', 34),
  Dhikr('لا إله إلا الله', 100),
  Dhikr('أستغفر الله', 100),
  Dhikr('سبحان الله وبحمده', 100),
  Dhikr('لا حول ولا قوة إلا بالله', 100),
  Dhikr('اللهم صل وسلم على نبينا محمد', 100),
];

/// تسبيح ما بعد الصلاة: أول ثلاثة أذكار بالترتيب.
const afterPrayer = 3;

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// ما حدث بعد ضغطة، لاختيار نوع الاهتزاز.
enum Tap { count, step, complete }

class TasbihState {
  final List<Dhikr> custom = [];
  final Map<String, int> days = {};
  final Map<String, int> _counts = {};
  int selected = 0, total = 0, step = 0, stepCount = 0;
  bool sequence = false, vibrate = true, sound = false;

  /// لون الحبات (فهرس في قائمة ألوان الشاشة).
  int bead = 0;

  List<Dhikr> get all => [...builtInDhikr, ...custom];
  Dhikr get current => all[sequence ? step : selected];
  int get count => sequence ? stepCount : _counts[current.text] ?? 0;
  int get target => current.target;

  /// التقدم داخل الدورة الحالية (يبقى ممتلئاً عند إتمامها).
  int get progress => target == 0 || count == 0 ? 0 : (count - 1) % target + 1;
  int get rounds => target == 0 ? 0 : count ~/ target;
  bool get sequenceDone =>
      sequence && step == afterPrayer - 1 && stepCount >= target;

  Tap tap(DateTime now) {
    if (sequenceDone) {
      step = 0;
      stepCount = 0;
    }
    total++;
    final key = dayKey(now);
    days[key] = (days[key] ?? 0) + 1;
    _trim();
    if (!sequence) {
      final next = count + 1;
      _counts[current.text] = next;
      return target > 0 && next % target == 0 ? Tap.complete : Tap.count;
    }
    stepCount++;
    if (stepCount < target) return Tap.count;
    if (step == afterPrayer - 1) return Tap.complete;
    step++;
    stepCount = 0;
    return Tap.step;
  }

  void select(int i) {
    sequence = false;
    selected = i.clamp(0, all.length - 1);
  }

  /// ينتقل إلى الذكر التالي، ويعود إلى الأول بعد الأخير.
  void next() => select(((sequence ? step : selected) + 1) % all.length);

  void startSequence() {
    sequence = true;
    step = 0;
    stepCount = 0;
  }

  /// يصفّر العدّاد الحالي فقط، وتبقى الإحصاءات.
  void reset() {
    if (sequence) {
      step = 0;
      stepCount = 0;
    } else {
      _counts.remove(current.text);
    }
  }

  bool add(String text, int target) {
    final clean = text.trim();
    if (clean.isEmpty || all.any((d) => d.text == clean)) return false;
    custom.add(Dhikr(clean, target.clamp(0, 100000)));
    select(all.length - 1);
    return true;
  }

  void remove(Dhikr d) {
    final chosen = all[selected].text;
    custom.removeWhere((c) => c.text == d.text);
    _counts.remove(d.text);
    final i = all.indexWhere((c) => c.text == chosen);
    selected = i < 0 ? 0 : i;
  }

  /// مجموع آخر [n] أيام، من الأقدم إلى اليوم.
  List<int> lastDays(DateTime now, [int n = 7]) => [
        for (var i = n - 1; i >= 0; i--)
          days[dayKey(DateTime(now.year, now.month, now.day - i))] ?? 0
      ];

  /// أيام متتالية فيها ذكر؛ يوم لم يبدأ بعد لا يقطع السلسلة.
  int streak(DateTime now) {
    bool has(int ago) =>
        days.containsKey(dayKey(DateTime(now.year, now.month, now.day - ago)));
    var ago = has(0) ? 0 : 1;
    var n = 0;
    while (has(ago)) {
      n++;
      ago++;
    }
    return n;
  }

  void _trim() {
    if (days.length <= 400) return;
    final keys = days.keys.toList()..sort();
    for (final k in keys.take(days.length - 400)) {
      days.remove(k);
    }
  }

  /// للتراجع عن آخر ضغطة.
  String encode() => jsonEncode({
        'custom': [
          for (final d in custom) [d.text, d.target]
        ],
        'days': days,
        'counts': _counts,
        'selected': selected,
        'total': total,
        'step': step,
        'stepCount': stepCount,
        'sequence': sequence,
        'vibrate': vibrate,
        'sound': sound,
        'bead': bead,
      });

  /// بيانات تالفة أو مفقودة تعطي حالة جديدة.
  static TasbihState decode(String? source) {
    final s = TasbihState();
    if (source == null) return s;
    try {
      final m = jsonDecode(source) as Map<String, dynamic>;
      for (final d in m['custom'] as List) {
        final row = d as List;
        s.custom.add(Dhikr(row[0] as String, row[1] as int));
      }
      s.days.addAll(Map<String, int>.from(m['days'] as Map));
      s._counts.addAll(Map<String, int>.from(m['counts'] as Map));
      s.selected = (m['selected'] as int).clamp(0, s.all.length - 1);
      s.total = m['total'] as int;
      s.step = (m['step'] as int).clamp(0, afterPrayer - 1);
      s.stepCount = m['stepCount'] as int;
      s.sequence = m['sequence'] == true;
      s.vibrate = m['vibrate'] != false;
      s.sound = m['sound'] == true;
      s.bead = m['bead'] as int? ?? 0;
      return s;
    } catch (_) {
      return TasbihState();
    }
  }
}
