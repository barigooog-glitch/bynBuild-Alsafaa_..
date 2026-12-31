import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_links.dart';
import '../app_settings.dart';
import '../l10n.dart';
import 'update_model.dart';

enum UpdatePhase {
  idle,
  downloading,
  verifying,
  ready, // الملف سليم وينتظر التثبيت
  installing,
  failed,
}

class UpdateError implements Exception {
  const UpdateError(this.message);

  /// مفتاح ترجمة عربي.
  final String message;
}

class Updater extends ChangeNotifier {
  Updater._();
  static final Updater instance = Updater._();

  static const _cacheKey = 'update_release';
  static const _checkedKey = 'update_checked';
  static const _laterVersionKey = 'update_later_version';
  static const _laterTimeKey = 'update_later_time';

  String currentVersion = '';
  Release? _latest;
  UpdatePhase phase = UpdatePhase.idle;
  double progress = 0;
  String error = '';

  String? _apk;
  bool _cancelled = false;
  HttpClient? _client;
  Timer? _poll;
  Future<void>? _loading;

  /// الإصدار الأحدث من المثبّت، أو null.
  Release? get available =>
      (_latest?.isNewerThan(currentVersion) ?? false) ? _latest : null;

  bool get mandatory => _latest?.isRequiredFor(currentVersion) ?? false;

  bool get busy =>
      phase == UpdatePhase.downloading || phase == UpdatePhase.verifying;

  /// يقرأ الإصدار المثبّت وآخر رد محفوظ (ليبقى التحديث الإجباري دون إنترنت).
  Future<void> load() =>
      _loading ??= _load().catchError((Object e) {
        _loading = null;
        throw e;
      });

  Future<void> _load() async {
    final info =
        await nativeChannel.invokeMapMethod<String, Object?>('appInfo');
    currentVersion = '${info?['version'] ?? ''}';
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_cacheKey);
    if (cached != null) {
      try {
        _latest = Release.fromGitHub(jsonDecode(cached));
      } catch (_) {
        await prefs.remove(_cacheKey);
      }
    }
    await nativeChannel.invokeMethod<void>(
        'scheduleUpdateCheck', {'repo': updateRepo});
  }

  /// يسأل GitHub عن أحدث إصدار. بدون [force] يكتفي بفحص كل 6 ساعات.
  Future<void> check({bool force = false}) async {
    await load();
    if (busy || phase == UpdatePhase.installing) return;
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    final age = now - (prefs.getInt(_checkedKey) ?? 0);
    if (!force && age >= 0 && age < const Duration(hours: 6).inMilliseconds) {
      return;
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(Uri.parse(
          'https://api.github.com/repos/$updateRepo/releases/latest'));
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
        ..set(HttpHeaders.userAgentHeader, 'AL-SAFA');
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 20));
      Release? release;
      if (response.statusCode == HttpStatus.ok) {
        release = Release.fromGitHub(jsonDecode(body));
      } else if (response.statusCode != HttpStatus.notFound) {
        throw UpdateError('تعذر الوصول إلى خادم التحديثات. حاول لاحقاً.');
      }
      if (release?.version != _latest?.version ||
          release?.sha256 != _latest?.sha256) {
        phase = UpdatePhase.idle;
        _apk = null;
      }
      _latest = release;
      if (release == null) {
        await prefs.remove(_cacheKey);
      } else {
        await prefs.setString(_cacheKey, body);
      }
      await prefs.setInt(_checkedKey, now);
      notifyListeners();
    } finally {
      client.close(force: true);
    }
  }

  /// هل نعرض النافذة تلقائياً؟ «لاحقاً» تؤجل الإصدار نفسه يوماً.
  Future<bool> shouldPrompt() async {
    final release = available;
    if (release == null) return false;
    if (mandatory) return true;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_laterVersionKey) != release.version) return true;
    final age = DateTime.now().millisecondsSinceEpoch -
        (prefs.getInt(_laterTimeKey) ?? 0);
    return age > const Duration(days: 1).inMilliseconds;
  }

  Future<void> postpone() async {
    final release = available;
    if (release == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_laterVersionKey, release.version);
    await prefs.setInt(_laterTimeKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// تنزيل ثم فحص البصمة والتوقيع ثم فتح مثبّت أندرويد.
  Future<void> downloadAndInstall() async {
    final release = available;
    if (release == null || busy) return;
    // قد يمسح النظام ملفات الذاكرة المؤقتة، فيعاد التنزيل عندها.
    final ready = _apk;
    if (ready != null && File(ready).existsSync()) return install();
    _apk = null;
    _cancelled = false;
    progress = 0;
    error = '';
    _set(UpdatePhase.downloading);
    File? part;
    try {
      final dir = await nativeChannel.invokeMethod<String>('updateDir');
      part = File('$dir/update.apk');
      await _download(release, part);
      _set(UpdatePhase.verifying);
      final problem = await nativeChannel.invokeMethod<String>(
          'verifyApk', {'path': part.path, 'sha256': release.sha256});
      if (problem != null) throw UpdateError(_problems[problem] ?? problem);
      _apk = part.path;
      _set(UpdatePhase.ready);
    } catch (e) {
      try {
        if (part != null && part.existsSync()) part.deleteSync();
      } on FileSystemException {
        // يُستبدل الملف في المحاولة التالية.
      }
      if (_cancelled) {
        _set(UpdatePhase.idle);
      } else {
        _fail(e);
      }
      return;
    }
    await install();
  }

  static const _problems = {
    'hash': 'الملف تالف أو غير مكتمل. أعد التنزيل.',
    'package': 'هذا الملف ليس تطبيق AL SAFA.',
    'older': 'رقم بناء الملف ليس أحدث من النسخة المثبتة.',
    'signature': 'توقيع الملف لا يطابق النسخة المثبتة، لذلك رُفض.',
  };

  Future<void> _download(Release release, File file) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    _client = client;
    IOSink? sink;
    try {
      final request = await client.getUrl(release.url);
      request.headers.set(HttpHeaders.userAgentHeader, 'AL-SAFA');
      final response =
          await request.close().timeout(const Duration(seconds: 30));
      if (response.statusCode != HttpStatus.ok) {
        throw const UpdateError('تعذر تنزيل التحديث.');
      }
      sink = file.openWrite();
      var received = 0;
      var percent = -1;
      // addStream يحترم سرعة الكتابة فلا يتراكم الملف في الذاكرة.
      await sink.addStream(response.timeout(const Duration(seconds: 30)).map(
        (chunk) {
          if (_cancelled) throw const UpdateError('أُلغي التنزيل.');
          received += chunk.length;
          if (received > release.size) {
            throw const UpdateError('الملف تالف أو غير مكتمل. أعد التنزيل.');
          }
          progress = received / release.size;
          final next = (progress * 100).floor();
          if (next != percent) {
            percent = next;
            notifyListeners();
          }
          return chunk;
        },
      ));
      await sink.flush();
      if (received != release.size) {
        throw const UpdateError('الملف تالف أو غير مكتمل. أعد التنزيل.');
      }
    } finally {
      try {
        await sink?.close();
      } catch (_) {
        // الخطأ الأصلي أهم.
      }
      client.close(force: true);
      _client = null;
    }
  }

  void cancel() {
    if (phase != UpdatePhase.downloading) return;
    _cancelled = true;
    _client?.close(force: true);
  }

  Future<void> install() async {
    final path = _apk;
    if (path == null) return;
    error = '';
    try {
      final allowed =
          await nativeChannel.invokeMethod<bool>('canInstall') ?? false;
      if (!allowed) {
        // يعود المستخدم من الإعدادات ثم يضغط «تثبيت».
        error = 'اسمح لتطبيق AL SAFA بتثبيت التطبيقات، ثم اضغط «تثبيت».';
        _set(UpdatePhase.ready);
        await nativeChannel.invokeMethod<void>('openInstallSettings');
        return;
      }
      _set(UpdatePhase.installing);
      await nativeChannel.invokeMethod<void>('installApk', {'path': path});
      _watchInstall();
    } catch (e) {
      _fail(e);
    }
  }

  void _watchInstall() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 1), (timer) async {
      final status =
          await nativeChannel.invokeMethod<String>('installStatus') ?? '';
      if (status.isEmpty || !timer.isActive) return;
      timer.cancel();
      if (status == 'aborted') {
        _set(UpdatePhase.ready);
      } else if (status != 'success') {
        error = 'تعذر التثبيت: {}';
        _detail = status;
        _set(UpdatePhase.failed);
      }
    });
  }

  String _detail = '';

  String get errorText => error.isEmpty ? '' : tr(error, _detail);

  void _fail(Object e) {
    _detail = '';
    if (e is UpdateError) {
      error = e.message;
    } else if (e is SocketException ||
        e is TimeoutException ||
        e is HttpException) {
      error = 'تعذر الاتصال. تحقق من الإنترنت.';
    } else {
      error = 'حدث خطأ: {}';
      _detail = e is PlatformException ? '${e.message}' : '$e';
    }
    _set(UpdatePhase.failed);
  }

  void _set(UpdatePhase value) {
    phase = value;
    notifyListeners();
  }
}
