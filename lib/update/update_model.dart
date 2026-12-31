/// منطق التحديث الخالص (دون Flutter) حتى يسهل اختباره.
library;

/// يستخرج [major, minor, patch] من نص مثل `v1.34.0` أو `1.34.0+36`.
List<int>? parseVersion(String text) {
  final m = RegExp(r'^\s*[vV]?(\d+)\.(\d+)\.(\d+)(?:[+\-].*)?\s*$')
      .firstMatch(text);
  if (m == null) return null;
  return [for (var i = 1; i <= 3; i++) int.parse(m[i]!)];
}

/// موجب إذا كان [a] أحدث من [b].
int compareVersions(List<int> a, List<int> b) {
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i].compareTo(b[i]);
  }
  return 0;
}

class Release {
  const Release({
    required this.version,
    required this.notes,
    required this.url,
    required this.size,
    required this.sha256,
    required this.mandatory,
    this.minVersion,
  });

  final String version;
  final String notes;
  final Uri url;
  final int size;
  final String sha256;
  final bool mandatory;
  final List<int>? minVersion;

  bool isNewerThan(String current) {
    final a = parseVersion(version), b = parseVersion(current);
    return a != null && b != null && compareVersions(a, b) > 0;
  }

  bool isRequiredFor(String current) {
    if (!isNewerThan(current)) return false;
    final min = minVersion;
    return mandatory ||
        (min != null && compareVersions(parseVersion(current)!, min) < 0);
  }

  /// يقرأ رد `releases/latest`. يعيد null إذا لم يكن فيه إصدار صالح للتثبيت:
  /// وسم غير مفهوم، أو لا يوجد ملف APK مع بصمة SHA-256.
  static Release? fromGitHub(Map<String, dynamic> json) {
    if (json['draft'] == true || json['prerelease'] == true) return null;
    final version = parseVersion('${json['tag_name']}');
    if (version == null) return null;

    final apks = [
      for (final a in (json['assets'] as List? ?? const []))
        if (a is Map && '${a['name']}'.toLowerCase().endsWith('.apk')) a,
    ];
    if (apks.isEmpty) return null;
    final apk = apks.firstWhere(
      (a) => '${a['name']}'.toLowerCase().startsWith('al-safa'),
      orElse: () => apks.first,
    );

    // البصمة يحسبها GitHub لكل ملف مرفوع.
    final digest = RegExp(r'^sha256:([0-9a-fA-F]{64})$')
        .firstMatch('${apk['digest']}');
    final url = Uri.tryParse('${apk['browser_download_url']}');
    final size = apk['size'];
    if (digest == null || url == null || url.scheme != 'https') return null;
    if (size is! int || size <= 0) return null;

    var mandatory = false;
    List<int>? minVersion;
    final notes = <String>[];
    for (final line in '${json['body'] ?? ''}'.split('\n')) {
      final text = line.trim();
      final min = RegExp(r'^min-version\s*:\s*(\S+)$', caseSensitive: false)
          .firstMatch(text);
      if (RegExp(r'^mandatory\s*:\s*(true|yes)$', caseSensitive: false)
          .hasMatch(text)) {
        mandatory = true;
      } else if (min != null) {
        minVersion = parseVersion(min[1]!);
      } else {
        // عرض نص عادي: نحذف رموز عناوين وتنسيق Markdown.
        notes.add(line
            .replaceFirst(RegExp(r'^\s*#{1,6}\s*'), '')
            .replaceAll('**', '')
            .trimRight());
      }
    }

    return Release(
      version: version.join('.'),
      notes: notes.join('\n').trim(),
      url: url,
      size: size,
      sha256: digest[1]!.toLowerCase(),
      mandatory: mandatory,
      minVersion: minVersion,
    );
  }
}
