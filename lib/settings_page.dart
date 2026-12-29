import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'prayer_calculator.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final settings = AppSettings.instance;

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('حدث خطأ: $e')));
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _change(VoidCallback change) => _run(() async {
        change();
        await settings.save();
        await settings.sync();
      });

  Future<void> _native(String method) =>
      _run(() => nativeChannel.invokeMethod<void>(method));

  Widget _button(IconData icon, String label, VoidCallback onPressed) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: OutlinedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon),
          label: Text(label),
        ),
      );

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
      );

  Future<void> _confirmReset() async {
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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _heading('المظهر والتصميم'),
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
          SwitchListTile(
            title: const Text('الإشعار الدائم'),
            subtitle: const Text('يعرض الصلاة القادمة والعد التنازلي'),
            value: settings.persistent,
            onChanged: (v) => _change(() => settings.persistent = v),
          ),
          SwitchListTile(
            title: const Text('إشعارات الصلاة بدون صوت'),
            subtitle: const Text('للصلوات التي أُوقف أذانها'),
            value: settings.silent,
            onChanged: (v) => _change(() => settings.silent = v),
          ),
          _heading('الأذان التلقائي لكل صلاة'),
          for (final p in prayerNames)
            SwitchListTile(
              title: Text(p),
              value: settings.adhan[p]!,
              onChanged: (v) => _change(() => settings.adhan[p] = v),
            ),
          ListTile(
            leading: const Icon(Icons.audio_file_outlined),
            title: const Text('اختيار صوت الأذان من الهاتف'),
            subtitle: Text(settings.adhanFile ?? 'لم يُختر: صوت المنبه الافتراضي'),
            onTap: () => _run(settings.pickAdhan),
          ),
          _button(Icons.play_arrow, 'تجربة الأذان', () => _native('testAdhan')),
          _button(Icons.stop, 'إيقاف الأذان', () => _native('stopAdhan')),
          _heading('ضبط المواقيت (بالدقائق)'),
          for (final p in prayerNames)
            ListTile(
              title: Text(p),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove),
                    onPressed: settings.offsets[p]! > -30
                        ? () => _change(
                              () => settings.offsets[p] =
                                  settings.offsets[p]! - 1,
                            )
                        : null,
                  ),
                  Text(
                    '${settings.offsets[p]}',
                    textDirection: TextDirection.ltr,
                  ),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: settings.offsets[p]! < 30
                        ? () => _change(
                              () => settings.offsets[p] =
                                  settings.offsets[p]! + 1,
                            )
                        : null,
                  ),
                ],
              ),
            ),
          _heading('الأذونات'),
          _button(
            Icons.notifications_active_outlined,
            'اختبار الإشعار',
            () => _native('testNotification'),
          ),
          _button(
            Icons.alarm,
            'إعدادات التنبيهات الدقيقة',
            () => _native('openExactAlarmSettings'),
          ),
          _button(
            Icons.settings,
            'إعدادات التطبيق والبطارية',
            () => _native('openAppSettings'),
          ),
          _button(Icons.restore, 'استعادة الإعدادات الافتراضية', _confirmReset),
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'المواقيت محسوبة فلكياً (فجر 18° وعشاء 17°). قارنها بالرزنامة '
              'الرسمية لمدينتك واضبط الدقائق عند الحاجة.',
            ),
          ),
        ],
      ),
    );
  }
}
