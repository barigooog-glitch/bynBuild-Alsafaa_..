import 'l10n.dart';
import 'package:flutter/material.dart';

import 'adhan_page.dart';
import 'ads.dart';
import 'app_links.dart';
import 'app_settings.dart';
import 'extras.dart';
import 'prayer_calculator.dart';
import 'update/update_ui.dart';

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
            .showSnackBar(SnackBar(content: Text(tr('حدث خطأ: {}', e))));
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
      ListTile(leading: Icon(icon), title: Text(tr(label)), onTap: onPressed);

  Widget _section(IconData icon, String title, List<Widget> children) => Card(
        elevation: 1,
        margin: const EdgeInsets.only(bottom: 10),
        child: ExpansionTile(
          shape: const Border(),
          leading: Icon(icon, color: Look.brown),
          title: Text(tr(title),
              style: const TextStyle(fontWeight: FontWeight.bold)),
          childrenPadding: const EdgeInsets.all(8),
          children: children,
        ),
      );

  static const cities = {
    'الجزائر العاصمة': (36.7538, 3.0588),
    'وهران': (35.6971, -0.6308),
    'قسنطينة': (36.3650, 6.6147),
    'عنابة': (36.9000, 7.7667),
    'البليدة': (36.4700, 2.8300),
    'تيبازة': (36.5897, 2.4475),
    'فوكة': (36.6700, 2.7400),
    'سطيف': (36.1900, 5.4100),
    'باتنة': (35.5560, 6.1740),
    'تلمسان': (34.8780, -1.3150),
    'بجاية': (36.7500, 5.0667),
    'ورقلة': (31.9500, 5.3333),
    'غرداية': (32.4900, 3.6700),
    'أدرار': (27.8700, -0.2900),
    'تمنراست': (22.7850, 5.5228),
  };

  Future<void> _call(String method, [Map<String, Object>? args]) =>
      _run(() => nativeChannel.invokeMethod<void>(method, args));

  void _url(String url) => _call('openUrl', {'url': url});

  void _mail(String subject) => _url(
      'mailto:$contactEmail?subject=${Uri.encodeComponent('AL SAFA: ${tr(subject)}')}');

  void _info(String title, String text) => showDialog<void>(
        context: context,
        builder: (_) =>
            AlertDialog(title: Text(tr(title)), content: Text(tr(text))),
      );

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('استعادة الإعدادات الافتراضية؟')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(tr('إلغاء'))),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(tr('تأكيد'))),
        ],
      ),
    );
    if (ok == true) await _run(settings.reset);
  }

  @override
  Widget build(BuildContext context) {
    final next = settings.nextPrayer(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: Text(tr('الإعدادات')), centerTitle: true),
      bottomNavigationBar: const AdBanner(),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(Look.art('mosque.jpg'),
                height: 130, fit: BoxFit.cover),
          ),
          const SizedBox(height: 10),
          _section(Icons.language, 'اللغة', [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'ar', label: Text('العربية')),
                ButtonSegment(value: 'en', label: Text('English')),
                ButtonSegment(value: 'fr', label: Text('Français')),
              ],
              selected: {lang},
              onSelectionChanged: (v) => _change(() => lang = v.first),
            ),
          ]),
          _section(Icons.color_lens, 'اختر واجهة تطبيقك', [
            for (final (skin, label, color) in const [
              ('blue', 'الوضع الأزرق', Color(0xff1e6cdb)),
              ('green', 'الوضع الأخضر', Color(0xff16804a)),
              ('brown', 'الوضع البني', Color(0xff9a5f2c)),
            ])
              ListTile(
                leading: CircleAvatar(backgroundColor: color, radius: 16),
                title: Text(tr(label)),
                trailing: settings.skin == skin
                    ? Icon(Icons.check_circle, color: color)
                    : null,
                selected: settings.skin == skin,
                selectedColor: color,
                onTap: () => _change(() => settings.skin = skin),
              ),
          ]),
          _section(Icons.palette, 'المظهر والتصميم', [
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(value: ThemeMode.system, label: Text(tr('تلقائي'))),
              ButtonSegment(value: ThemeMode.dark, label: Text(tr('ليلي'))),
              ButtonSegment(value: ThemeMode.light, label: Text(tr('نهاري'))),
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
          Text(tr('حجم الخط')),
          Slider(
            min: 0.9,
            max: 1.3,
            divisions: 4,
            value: settings.fontScale,
            onChanged: (v) => setState(() => settings.fontScale = v),
            onChangeEnd: (_) => _change(() {}),
          ),
          ]),
          _section(Icons.location_on, tr('الموقع: {}', tr(settings.city)), [
            _button(Icons.my_location, 'تحديد الموقع تلقائياً',
                () => _run(settings.locate)),
            TextField(
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                  labelText: tr('ابحث: البلدية، البلد'),
                  prefixIcon: const Icon(Icons.search)),
              onSubmitted: (q) => _run(() => settings.search(q)),
            ),
            for (final c in cities.entries)
              ListTile(
                title: Text(tr(c.key)),
                trailing: settings.city == c.key
                    ? const Icon(Icons.push_pin)
                    : null,
                onTap: () => _change(() {
                  settings.city = c.key;
                  settings.country = 'DZ';
                  settings.autoLocate = false;
                  settings.latitude = c.value.$1;
                  settings.longitude = c.value.$2;
                }),
              ),
          ]),
          _section(Icons.volume_up, 'الأذان والإشعارات', [
          SwitchListTile(
            title: Text(tr('الإشعار الدائم')),
            subtitle: Text(tr('يعرض الصلاة القادمة والعد التنازلي')),
            value: settings.persistent,
            onChanged: (v) => _change(() => settings.persistent = v),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.vibration),
            title: Text(tr('الاهتزاز عند الأذان')),
            subtitle: Text(tr('مرة واحدة عند دخول وقت كل صلاة')),
            value: settings.vibrate,
            onChanged: (v) async {
              await _change(() => settings.vibrate = v);
              // تجربة فورية عند التفعيل ليعرف المستخدم شكل الاهتزاز.
              if (v) await _native('testVibration');
            },
          ),
          ListTile(title: Text(tr('الأذان التلقائي لكل صلاة'))),
          for (final p in prayerNames)
            SwitchListTile(
              title: Text(tr(p)),
              value: settings.adhan[p]!,
              onChanged: (v) => _change(() => settings.adhan[p] = v),
            ),
          _button(
            Icons.library_music,
            'أصوات الأذان',
            () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const AdhanPage()),
            ),
          ),
          _button(Icons.play_arrow, 'تجربة الأذان', () => _native('testAdhan')),
          _button(Icons.stop, 'إيقاف الأذان', () => _native('stopAdhan')),
          ]),
          _section(Icons.tune, 'ضبط المواقيت (بالدقائق)', [
            for (final p in prayerNames)
              ListTile(
                title: Text(tr(p)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove),
                      onPressed: settings.offsets[p]! <= -30
                          ? null
                          : () => _change(() =>
                              settings.offsets[p] = settings.offsets[p]! - 1),
                    ),
                    SizedBox(
                      width: 36,
                      child: Text('${settings.offsets[p]}',
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.ltr),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: settings.offsets[p]! >= 30
                          ? null
                          : () => _change(() =>
                              settings.offsets[p] = settings.offsets[p]! + 1),
                    ),
                  ],
                ),
              ),
          ]),
          _section(Icons.security, 'الأذونات', [
            _button(Icons.notifications_active, 'اختبار الإشعار',
                () => _native('testNotification')),
            _button(Icons.alarm, 'التنبيهات الدقيقة',
                () => _native('openExactAlarmSettings')),
            _button(Icons.battery_saver, 'إعدادات التطبيق والبطارية',
                () => _native('openAppSettings')),
          ]),
          _section(Icons.mosque, 'المساجد القريبة', [
            _button(Icons.map, 'عرض المساجد والاتجاهات في الخرائط',
                () => _native('nearbyMosques')),
          ]),
          _section(Icons.event, 'تقويم Google', [
            _button(
              Icons.add_alarm,
              tr('إضافة صلاة {} القادمة إلى التقويم', tr(next.key)),
              () => _call('calendar', {
                'title': tr('صلاة {}', tr(next.key)),
                'begin': next.value.millisecondsSinceEpoch,
              }),
            ),
          ]),
          if (contactEmail.isNotEmpty)
            _section(Icons.mail, 'تواصل معنا', [
              for (final t in ['رسالة', 'الإبلاغ عن خطأ', 'اقتراح ميزة'])
                _button(Icons.edit, t, () => _mail(t)),
            ]),
          if (links.values.any((v) => v.isNotEmpty))
            _section(Icons.public, 'المواقع الاجتماعية', [
              for (final l in links.entries)
                if (l.value.isNotEmpty)
                  _button(Icons.link, l.key, () => _url(l.value)),
            ]),
          _section(Icons.system_update, 'التحديثات', [
            _button(Icons.refresh, 'التحقق من التحديثات',
                () => checkForUpdate(context, manual: true)),
          ]),
          _section(Icons.info, 'حول التطبيق', [
            _button(
                Icons.info_outline,
                'حول AL SAFA',
                () => _info('AL SAFA',
                    'مواقيت الصلاة والأذان والقرآن والأذكار.')),
            _button(Icons.star, 'قيّم التطبيق', () => _url(storeUrl)),
            _button(Icons.share, 'شارك التطبيق',
                () => _call('share', {'text': '${tr('تطبيق AL SAFA')}\n$storeUrl'})),
            _button(
                Icons.privacy_tip,
                'الخصوصية',
                () => _info('الخصوصية',
                    'إعداداتك وموقعك تُحفظ على هاتفك. تعرض Google AdMob إعلانات وقد تجمع بيانات الجهاز.')),
            FutureBuilder<bool>(
              future: Ads.privacyOptionsRequired(),
              builder: (_, snapshot) => snapshot.data == true
                  ? _button(Icons.ads_click, 'خيارات خصوصية الإعلانات',
                      Ads.showPrivacyOptions)
                  : const SizedBox.shrink(),
            ),
            ListTile(title: Text(tr('الإصدار {}', appVersion))),
          ]),
          _button(Icons.restore, 'استعادة الإعدادات الافتراضية', _confirmReset),
        ],
      ),
    );
  }
}
