import 'dart:io';

import 'package:al_safa/app_links.dart';
import 'package:al_safa/update/update_model.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> release({
  String tag = 'v1.35.0',
  String body = '## جديد\n- **ميزة**',
  Object? digest =
      'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
}) =>
    {
      'tag_name': tag,
      'body': body,
      'assets': [
        {
          'name': 'al-safa-1.35.0.apk',
          'browser_download_url': 'https://github.com/a/b/x.apk',
          'size': 10,
          'digest': digest,
        }
      ],
    };

void main() {
  test('versions compare numerically', () {
    expect(compareVersions(parseVersion('v1.10.0')!, parseVersion('1.9.9')!),
        greaterThan(0));
    expect(parseVersion('1.34.0+36'), [1, 34, 0]);
    expect(parseVersion('nightly'), isNull);
  });

  test('an optional release', () {
    final r = Release.fromGitHub(release())!;
    expect(r.isNewerThan('1.34.0'), isTrue);
    expect(r.isNewerThan('1.35.0'), isFalse);
    expect(r.isRequiredFor('1.34.0'), isFalse);
    expect(r.notes, 'جديد\n- ميزة');
  });

  test('mandatory and min-version lines', () {
    final all = Release.fromGitHub(release(body: 'x\r\nmandatory: true'))!;
    expect(all.isRequiredFor('1.34.0'), isTrue);
    expect(all.isRequiredFor('1.35.0'), isFalse);
    expect(all.notes, 'x');
    final old = Release.fromGitHub(release(body: 'min-version: 1.34.0'))!;
    expect(old.isRequiredFor('1.33.0'), isTrue);
    expect(old.isRequiredFor('1.34.0'), isFalse);
  });

  test('releases that cannot be verified are ignored', () {
    expect(Release.fromGitHub(release(digest: null)), isNull);
    expect(Release.fromGitHub(release(tag: 'beta')), isNull);
    expect(Release.fromGitHub({...release(), 'assets': <Object>[]}), isNull);
    expect(Release.fromGitHub({...release(), 'prerelease': true}), isNull);
  });

  test('the version shown in the app matches pubspec', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: $appVersion+'));
  });
}
