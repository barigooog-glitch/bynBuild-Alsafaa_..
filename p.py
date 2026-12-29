import re
def sub(f,a,b,n=1):
    s=open(f).read(); assert a in s,(f,a); open(f,'w').write(s.replace(a,b,n))
f='lib/extras.dart'; s=open(f).read(); open(f,'w').write(s[:s.index('class AdhkarPage')])
f='lib/home_page.dart'
sub(f,"import 'app_settings.dart';","import 'adhkar_page.dart';\nimport 'app_settings.dart';\nimport 'quran_page.dart';")
sub(f,"'قريباً', picture('quran'),\n                () => _message('قسم القرآن الكريم قيد الإعداد'))","'60 حزباً', picture('quran'),\n                () => _open(const QuranPage()))")
sub(f,"gradient: Look.gradient,\n                    borderRadius: BorderRadius.circular(30),","color: remaining.inMinutes < 30 ? Colors.red.shade700 : null,\n                    gradient: remaining.inMinutes < 30 ? null : Look.gradient,\n                    borderRadius: BorderRadius.circular(30),")
sub(f,"settings.dark = !settings.dark;","settings.themeMode = Theme.of(context).brightness == Brightness.dark\n            ? ThemeMode.light\n            : ThemeMode.dark;")
f='lib/app_settings.dart'
sub(f,"bool dark = false;\n  bool brown = true;","ThemeMode themeMode = ThemeMode.system;\n  int seed = 0xffc98a1b;\n  double fontScale = 1;")
sub(f,"dark = _prefs.getBool('dark') ?? false;\n    brown = _prefs.getBool('brown') ?? true;","themeMode = ThemeMode.values[_prefs.getInt('themeMode') ??\n        (_prefs.getBool('dark') == true ? 2 : 0)];\n    seed = _prefs.getInt('seed') ?? 0xffc98a1b;\n    fontScale = _prefs.getDouble('fontScale') ?? 1;")
sub(f,"await _prefs.setBool('dark', dark);\n    await _prefs.setBool('brown', brown);","await _prefs.setInt('themeMode', themeMode.index);\n    await _prefs.setInt('seed', seed);\n    await _prefs.setDouble('fontScale', fontScale);")
sub(f,"  Map<String, DateTime> timesFor","""  Future<void> reset() async {
    themeMode = ThemeMode.system;
    seed = 0xffc98a1b;
    fontScale = 1;
    persistent = true;
    silent = true;
    for (final p in prayerNames) {
      adhan[p] = true;
      offsets[p] = 0;
    }
    await save();
    await sync();
  }

  Map<String, DateTime> timesFor""")
sub(f,"import 'package:flutter/foundation.dart';","import 'package:flutter/material.dart';")
f='lib/main.dart'
sub(f,"final seed =\n            settings.brown ? const Color(0xff9b7653) : const Color(0xff397c75);","final seed = Color(settings.seed);")
sub(f,"themeMode: settings.dark ? ThemeMode.dark : ThemeMode.light,","themeMode: settings.themeMode,\n          builder: (context, child) => MediaQuery(\n            data: MediaQuery.of(context)\n                .copyWith(textScaler: TextScaler.linear(settings.fontScale)),\n            child: child!,\n          ),")
sub(f,"0xfff8f6f2","0xfffff8ea")
f='lib/settings_page.dart'
s=open(f).read()
a=s.index('          SwitchListTile(\n            title: const Text(\'الوضع المظلم'); b=s.index('          SwitchListTile(\n            title: const Text(\'الإشعار الدائم')
s=s[:a]+"""          _heading('المظهر والتصميم'),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('تلقائي')),
              ButtonSegment(value: ThemeMode.dark, label: Text('ليلي')),
              ButtonSegment(value: ThemeMode.light, label: Text('نهاري')),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (v) =>
                _change(() => settings.themeMode = v.first),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (final c in [0xffc98a1b, 0xff397c75, 0xff3a6fd8, 0xff9a5f2c])
                IconButton(
                  iconSize: 36,
                  color: Color(c),
                  icon: Icon(
                      settings.seed == c ? Icons.check_circle : Icons.circle),
                  onPressed: () => _change(() => settings.seed = c),
                ),
            ],
          ),
          const Text('حجم الخط'),
          Slider(
            min: 0.9,
            max: 1.3,
            divisions: 4,
            value: settings.fontScale,
            onChanged: (v) => setState(() => settings.fontScale = v),
            onChangeEnd: (_) => _change(() {}),
          ),
          _heading('الصلاة والأذان والإشعارات'),
"""+s[b:]
s=s.replace("          const Padding(\n            padding: EdgeInsets.only(top: 12),","""          _button(Icons.restore, 'استعادة الإعدادات الافتراضية', _confirmReset),
          const Padding(
            padding: EdgeInsets.only(top: 12),""")
s=s.replace("  @override\n  Widget build","""  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('استعادة الإعدادات الافتراضية؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('تأكيد')),
        ],
      ),
    );
    if (ok == true) await _run(settings.reset);
  }

  @override
  Widget build""")
open(f,'w').write(s)
sub('android/app/src/main/kotlin/dz/alsafa/app/Notifications.kt',"if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) builder.setChronometerCountDown(true)","""if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) builder.setChronometerCountDown(true)
            // أحمر في آخر 30 دقيقة (يتحدث كل دقيقة).
            if (next.time - System.currentTimeMillis() <= 30 * 60_000L) {
                builder.setColor(0xFFD32F2F.toInt()).setColorized(true)
            }""")
sub('pubspec.yaml','    - assets/images/','    - assets/images/\n    - assets/data/')
sub('pubspec.yaml','1.2.0+3','1.3.0+4')
