import 'l10n.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'adhan_page.dart';
import 'adhkar_page.dart';
import 'app_settings.dart';
import 'qibla_page.dart';
import 'quran_page.dart';
import 'extras.dart';
import 'library/library_page.dart';
import 'settings_page.dart';
import 'tasbih/tasbih_page.dart';
import 'worship/worship_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final settings = AppSettings.instance;
  final _scroll = ScrollController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() => _run(() async {
        await nativeChannel.invokeMethod<void>('requestNotifications');
        await settings.sync();
        final asked = await _askedToLocate();
        if (asked || settings.autoLocate) await settings.locate();
      });

  /// هل فُتح التطبيق بزر «تحديث الموقع» في الإشعار؟
  Future<bool> _askedToLocate() async =>
      await nativeChannel.invokeMethod<bool>('consumeLocate') ?? false;

  Future<void> _resume() async {
    if (await _askedToLocate()) await settings.locate();
    await settings.sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _run(_resume);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, [String? done]) async {
    try {
      await action();
      if (done != null) _message(done);
    } catch (e) {
      _message(tr('حدث خطأ: {}', e));
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(text))));
  }

  void _open(Widget page) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => page),
      );

  void _openSettings() => _open(const SettingsPage());

  void _toggleDark() => _run(() async {
        settings.themeMode = Theme.of(context).brightness == Brightness.dark
            ? ThemeMode.light
            : ThemeMode.dark;
        await settings.save();
      });

  void _locate() =>
      _run(settings.locate, 'تم تحديث الموقع وإعادة جدولة التنبيهات');

  String _countdown(Duration d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final now = DateTime.now();
    final times = settings.timesFor(now);
    final next = settings.nextPrayer(now);

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Scaffold(
        backgroundColor: look.background,
        body: ListView(
          controller: _scroll,
          padding: EdgeInsets.zero,
          children: [
            _header(look),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              child: Column(
                children: [
                  _dateBar(look, now),
                  const SizedBox(height: 10),
                  _nextCard(look, next.key, next.value.difference(now)),
                  const SizedBox(height: 10),
                  _timesRow(look, now, times, next.key),
                  const SizedBox(height: 10),
                  _actions(look),
                  const SizedBox(height: 10),
                  _grid(look),
                  const SizedBox(height: 10),
                  _featureCard(look, Icons.touch_app, 'المسبحة الإلكترونية',
                      'عدّاد وأهداف وإحصاءات', const TasbihPage()),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: _bottomBar(look),
      ),
    );
  }

  Widget _header(Look look) {
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black],
              stops: [0, .3],
            ).createShader(rect),
            child: Image.asset(
              Look.art('mosque.jpg'),
              fit: BoxFit.fitWidth,
              color: look.dark ? Colors.black54 : null,
              colorBlendMode: BlendMode.darken,
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(14, top + 10, 14, 100),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _round(look, Icons.settings, 'الإعدادات', _openSettings),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      tr('الصفى الإسلامي'),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: look.ink,
                      ),
                    ),
                    Text('Al-Safa', style: TextStyle(color: look.ink)),
                    Text(
                      tr('بالصلاة .. نرتقي'),
                      style: TextStyle(color: look.ink),
                    ),
                  ],
                ),
              ),
              _round(
                look,
                look.dark ? Icons.light_mode : Icons.dark_mode,
                'الوضع الليلي',
                _toggleDark,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _round(Look look, IconData icon, String tip, VoidCallback onTap) =>
      IconButton.filled(
        tooltip: tr(tip),
        onPressed: onTap,
        style: IconButton.styleFrom(
          backgroundColor: Look.classic ? Look.brown : look.card,
          foregroundColor: Look.classic ? Colors.white : look.ink,
        ),
        icon: Icon(icon, shadows: iconGlow),
      );

  Widget _dateBar(Look look, DateTime now) {
    Widget cell(IconData icon, String label, String value) => Expanded(
          child: Column(
            children: [
              Icon(icon, color: Look.brown, size: 22, shadows: iconGlow),
              FittedBox(
                  child: Text(tr(label),
                      style: TextStyle(fontSize: 11, color: look.ink))),
              FittedBox(
                child: Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: look.ink,
                  ),
                ),
              ),
            ],
          ),
        );

    return Panel(
      child: Row(
        children: [
          cell(Icons.calendar_month, 'التاريخ الميلادي',
              DateFormat('yyyy-MM-dd', 'en').format(now)),
          cell(Icons.location_on, 'المدينة', tr(settings.city)),
          cell(Icons.nightlight_round, 'التاريخ الهجري', hijriDate(now)),
        ],
      ),
    );
  }

  Widget _nextCard(Look look, String name, Duration remaining) {
    Widget art(String file) => ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(
            Look.art('$file.jpg'),
            width: 72,
            height: 96,
            fit: BoxFit.cover,
          ),
        );

    final ink = Look.classic ? look.ink : Colors.white;

    return Panel(
      selected: !Look.classic,
      child: Row(
        children: [
          art('dome'),
          Expanded(
            child: Column(
              children: [
                Text(tr('الصلاة القادمة'), style: TextStyle(color: ink)),
                Text(
                  tr('صلاة {}', tr(name)),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                  decoration: BoxDecoration(
                    color: remaining.inMinutes < 30 ? Colors.red.shade700 : null,
                    gradient: remaining.inMinutes < 30 ? null : Look.gradient,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: FittedBox(
                    child: Text(
                      _countdown(remaining),
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          art('allah'),
        ],
      ),
    );
  }

  Widget _timesRow(
    Look look,
    DateTime now,
    Map<String, DateTime> times,
    String next,
  ) {
    // الشروق للعرض فقط، ولا يدخل في جدولة الأذان.
    final items = <(String, DateTime, IconData)>[
      ('الفجر', times['الفجر']!, Icons.wb_twilight),
      ('الشروق', sunrise(settings, now), Icons.wb_sunny_outlined),
      ('الظهر', times['الظهر']!, Icons.wb_sunny),
      ('العصر', times['العصر']!, Icons.mosque_outlined),
      ('المغرب', times['المغرب']!, Icons.mosque),
      ('العشاء', times['العشاء']!, Icons.nightlight_round),
    ];

    return Row(
      children: [
        for (final (name, time, icon) in items)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Panel(
                selected: name == next,
                padding:
                    const EdgeInsets.symmetric(horizontal: 3, vertical: 10),
                child: Column(
                  children: [
                    Icon(icon,
                        color: name == next ? Colors.white : Look.brown,
                        shadows: iconGlow),
                    const SizedBox(height: 4),
                    for (final text in [tr(name), DateFormat('HH:mm').format(time)])
                      FittedBox(
                        child: Text(
                          text,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: name == next ? Colors.white : look.ink,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _actions(Look look) {
    Widget action(IconData icon, String label, VoidCallback onTap) => Panel(
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Look.brown, size: 20, shadows: iconGlow),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  child: Text(tr(label), style: TextStyle(color: look.ink)),
                ),
              ),
            ],
          ),
        );

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: action(
            Icons.refresh,
            'تحديث مواقيت الصلاة',
            () => _run(settings.sync, 'تم تحديث المواقيت والتنبيهات'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: action(Icons.location_on, 'تغيير الموقع', _locate),
        ),
      ],
    );
  }

  Widget _featureCard(Look look, IconData icon, String title, String subtitle,
          Widget page) =>
      Panel(
        onTap: () => _open(page),
        child: Row(
          children: [
            GlowBadge(
              child: Icon(icon, size: 30, color: Color(Look.classic ? 0xff6b3a17 : 0xff1c5a8c)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(title),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: look.ink,
                    ),
                  ),
                  Text(
                    tr(subtitle),
                    style: TextStyle(fontSize: 11, color: look.ink),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Look.brown),
          ],
        ),
      );

  Widget _grid(Look look) {
    Widget tile(String title, String subtitle, Widget art, VoidCallback onTap) =>
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Panel(
              onTap: onTap,
              child: Column(
                children: [
                  SizedBox(height: 64, child: Center(child: GlowBadge(child: art))),
                  const SizedBox(height: 4),
                  FittedBox(
                    child: Text(
                      tr(title),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: look.ink,
                      ),
                    ),
                  ),
                  FittedBox(
                    child: Text(
                      tr(subtitle),
                      style: TextStyle(fontSize: 11, color: look.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    Widget icon(IconData data) => Icon(data, size: 32, color: Color(Look.classic ? 0xff6b3a17 : 0xff1c5a8c));
    Widget picture(String file) => ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: Image.asset(Look.art('$file.jpg'),
              width: 46, height: 46, fit: BoxFit.cover),
        );

    return Column(
      children: [
        Row(
          children: [
            tile('المسجد القريب', 'ابحث عن مسجدك', icon(Icons.mosque), () {
              _run(() => nativeChannel.invokeMethod<void>('nearbyMosques'));
            }),
            tile('الأذكار', 'طمأنينة قلبك', picture('tasbih'),
                () => _open(const AdhkarPage())),
            tile('القرآن الكريم', '60 حزباً', picture('quran'),
                () => _open(Builder(
                    builder: (c) => Theme(
                        data: quranTheme(c), child: const QuranPage())))),
          ],
        ),
        Row(
          children: [
            tile('الوضع الليلي', 'راحة لعينيك', icon(Icons.palette),
                _toggleDark),
            tile('الإشعارات', 'تنبيهات ذكية', icon(Icons.notifications),
                _openSettings),
            tile('اتجاه القبلة', 'من موقعك', icon(Icons.explore),
                () => _open(const QiblaPage())),
          ],
        ),
      ],
    );
  }

  Widget _bottomBar(Look look) {
    Widget item(IconData icon, String label, VoidCallback onTap,
            {bool active = false}) =>
        Expanded(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Ink(
              padding: const EdgeInsets.symmetric(vertical: 7),
              decoration: BoxDecoration(
                gradient: active ? Look.gradient : null,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon,
                      color: active ? Colors.white : Look.brown,
                      shadows: iconGlow),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      tr(label),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: active ? Colors.white : look.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    void toTop() => _scroll.animateTo(0,
        duration: const Duration(milliseconds: 300), curve: Curves.easeOut);

    Widget section(String icon, String label, Widget page) => Expanded(
          child: InkWell(
            onTap: () => _open(page),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(Look.art('ic_$icon.png'),
                      width: 34, height: 34),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(tr(label),
                          style: TextStyle(
                              fontWeight: FontWeight.bold, color: look.ink)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    return Material(
      color: look.card,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(children: [
                section('library', 'المكتبة الإسلامية', const LibraryPage()),
                section('worship', 'متابعة العبادات', const WorshipPage()),
              ]),
              Row(
              children: [
                item(Icons.mosque, 'الصلوات', toTop),
                item(Icons.volume_up, 'أصوات الأذان', () => _open(const AdhanPage())),
                item(Icons.home, 'الرئيسية', toTop, active: true),
                item(Icons.settings, 'الإعدادات', _openSettings),
                item(Icons.auto_awesome, 'الأذكار',
                    () => _open(const AdhkarPage())),
              ],
            ),
            ],
          ),
        ),
      ),
    );
  }
}
