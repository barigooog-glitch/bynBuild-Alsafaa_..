import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'app_settings.dart';
import 'settings_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final settings = AppSettings.instance;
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
      });

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _run(settings.sync);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, [String? done]) async {
    try {
      await action();
      if (done != null) _message(done);
    } catch (e) {
      _message('حدث خطأ: $e');
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _countdown(Duration d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final times = settings.timesFor(now);
    final next = settings.nextPrayer(now);
    final remaining = next.value.difference(now);
    final soon = remaining.inMinutes < 30;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/alsafa-app-icon-1024.png',
              width: 34,
              height: 34,
              cacheWidth: 102,
            ),
            const SizedBox(width: 8),
            const Text(
              'الصفى الإسلامي',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'الإعدادات',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _Glass(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(settings.city, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(DateFormat('EEEE، d MMMM yyyy', 'ar').format(now)),
                const SizedBox(height: 16),
                Text(
                  next.key,
                  style: theme.textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const Text('الصلاة القادمة'),
                const SizedBox(height: 12),
                Text(
                  _countdown(remaining),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    color: soon ? Colors.red : theme.colorScheme.primary,
                  ),
                ),
                const Text('الوقت المتبقي'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'مواقيت الصلاة',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          for (final entry in times.entries)
            _Glass(
              child: Row(
                children: [
                  Icon(Icons.access_time, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      entry.key,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    DateFormat('HH:mm').format(entry.value),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _run(settings.sync, 'تم تحديث المواقيت والتنبيهات'),
            icon: const Icon(Icons.refresh),
            label: const Text('تحديث مواقيت الصلاة'),
          ),
          OutlinedButton.icon(
            onPressed: () =>
                _run(settings.locate, 'تم تحديث الموقع وإعادة جدولة التنبيهات'),
            icon: const Icon(Icons.my_location),
            label: const Text('استخدام موقعي الحالي'),
          ),
        ],
      ),
    );
  }
}

class _Glass extends StatelessWidget {
  const _Glass({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: .78),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.outline.withValues(alpha: .15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .04),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: child,
    );
  }
}
