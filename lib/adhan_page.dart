import 'l10n.dart';
import 'package:flutter/material.dart';

import 'app_settings.dart';

class AdhanPage extends StatefulWidget {
  const AdhanPage({super.key});

  @override
  State<AdhanPage> createState() => _AdhanPageState();
}

class _AdhanPageState extends State<AdhanPage> {
  static const sounds = [
    'أحمد عبد الله بصراوي',
    'حسان رشاد زبيدي',
    'عبد الله أسعد ريس',
    'أذان الحرم المكي 1',
    'أذان الحرم المكي 2',
    'أذان إضافي',
    'سيراج العزاوي',
    'محمد اللحيدان',
  ];
  final settings = AppSettings.instance;

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr('حدث خطأ: {}', e))));
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _select(int i) => _run(() async {
        await nativeChannel
            .invokeMethod<void>('setAdhan', {'res': 'adhan_${i + 1}'});
        settings.adhanFile = sounds[i];
        await settings.save();
        await nativeChannel.invokeMethod<void>('testAdhan');
      });

  @override
  Widget build(BuildContext context) {
    final current = settings.adhanFile ?? sounds.first;
    return Scaffold(
      appBar: AppBar(title: Text(tr('أصوات الأذان'))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (var i = 0; i < sounds.length; i++)
            Card(
              child: ListTile(
                leading: Icon(current == sounds[i]
                    ? Icons.check_circle
                    : Icons.volume_up),
                title: Text(tr(sounds[i])),
                onTap: () => _select(i),
              ),
            ),
          ListTile(
            leading: const Icon(Icons.audio_file),
            title: Text(tr('اختيار ملف من الهاتف')),
            subtitle:
                sounds.contains(current) ? null : Text(current),
            onTap: () => _run(settings.pickAdhan),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.stop),
            label: Text(tr('إيقاف الأذان')),
            onPressed: () =>
                _run(() => nativeChannel.invokeMethod<void>('stopAdhan')),
          ),
        ],
      ),
    );
  }
}
