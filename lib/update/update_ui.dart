import 'package:flutter/material.dart';

import '../l10n.dart';
import 'updater.dart';

bool _open = false;

/// يفحص ثم يعرض شاشة التحديث. التلقائي صامت عند الفشل، واليدوي يبلّغ النتيجة.
Future<void> checkForUpdate(BuildContext context,
    {bool manual = false, bool force = false}) async {
  final updater = Updater.instance;
  final messenger = ScaffoldMessenger.of(context);
  void say(String key) =>
      messenger.showSnackBar(SnackBar(content: Text(tr(key))));

  try {
    await updater.load();
    // الإجباري المحفوظ يظهر فوراً قبل انتظار الشبكة.
    if (!manual && updater.mandatory && context.mounted) _show(context);
    await updater.check(force: manual || force);
  } catch (_) {
    if (manual) say('تعذر الاتصال. تحقق من الإنترنت.');
    return;
  }
  if (!context.mounted) return;
  if (manual && updater.available == null) {
    say('لديك أحدث إصدار.');
  } else if (manual || await updater.shouldPrompt()) {
    if (context.mounted) _show(context);
  }
}

Future<void> _show(BuildContext context) async {
  if (_open || Updater.instance.available == null) return;
  _open = true;
  await Navigator.of(context).push(MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => const UpdatePage(),
  ));
  _open = false;
}

class UpdatePage extends StatelessWidget {
  const UpdatePage({super.key});

  @override
  Widget build(BuildContext context) {
    final updater = Updater.instance;
    return ListenableBuilder(
      listenable: updater,
      builder: (context, _) {
        final release = updater.available;
        final required = updater.mandatory;
        final theme = Theme.of(context);
        final percent = (updater.progress * 100).floor();
        return PopScope(
          canPop: !required,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) {
              updater.cancel();
              updater.postpone();
            }
          },
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: !required,
              title: Text(tr('تحديث متوفر')),
              centerTitle: true,
            ),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(Icons.system_update,
                        size: 64, color: theme.colorScheme.primary),
                    const SizedBox(height: 12),
                    Text(
                      release == null
                          ? tr('لديك أحدث إصدار.')
                          : tr('الإصدار {}', release.version),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge,
                    ),
                    if (release != null) ...[
                      Text(
                        '${(release.size / 1048576).toStringAsFixed(1)} MB',
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.ltr,
                      ),
                      if (required)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            tr('هذا التحديث إجباري لمواصلة استخدام التطبيق.'),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                    ],
                    const SizedBox(height: 12),
                    Expanded(
                      child: Card(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Text(release?.notes ?? ''),
                        ),
                      ),
                    ),
                    if (updater.errorText.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          updater.errorText,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    if (updater.busy) ...[
                      LinearProgressIndicator(
                        value: updater.phase == UpdatePhase.downloading
                            ? updater.progress
                            : null,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        updater.phase == UpdatePhase.downloading
                            ? tr('جارٍ التنزيل… {}%', percent)
                            : tr('جارٍ التحقق من الملف…'),
                        textAlign: TextAlign.center,
                      ),
                      if (updater.phase == UpdatePhase.downloading)
                        TextButton(
                          onPressed: updater.cancel,
                          child: Text(tr('إلغاء')),
                        ),
                    ] else if (release != null) ...[
                      FilledButton.icon(
                        onPressed: updater.downloadAndInstall,
                        icon: const Icon(Icons.download),
                        label: Text(tr(switch (updater.phase) {
                          UpdatePhase.ready ||
                          UpdatePhase.installing =>
                            'تثبيت',
                          UpdatePhase.failed => 'إعادة المحاولة',
                          _ => 'تنزيل وتثبيت',
                        })),
                      ),
                    ],
                    if (!required && !updater.busy)
                      TextButton(
                        onPressed: () => Navigator.maybePop(context),
                        child: Text(tr('لاحقاً')),
                      ),
                    // تراجع الناشر عن الإجبار أو الإصدار يظهر بعد إعادة الفحص.
                    if (required && !updater.busy)
                      TextButton(
                        onPressed: () => updater
                            .check(force: true)
                            .catchError((Object _) {}),
                        child: Text(tr('إعادة الفحص')),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
