import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_manifest.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('REL-1 no forbidden permission', () {
    final xml = read('android/app/src/main/AndroidManifest.xml');
    expect(findForbiddenPermissions(xml), isEmpty);
    expect(
      findForbiddenPermissions(
        '<uses-permission android:name="android.permission.INTERNET" />',
      ),
      ['android.permission.INTERNET'],
    );
  });

  test('REL-2 releases are signed, checked in CI and ask little', () {
    expect(read('android/app/build.gradle.kts'), contains('key.properties'));
    expect(read('.gitignore'), contains('android/key.properties'));
    for (final workflow in ['ci', 'release']) {
      final yaml = read('.github/workflows/$workflow.yml');
      expect(yaml, contains('tool/check_manifest.dart'));
      expect(yaml, contains('scripts/check_apk_permissions.sh'));
    }
  });

  test('REL-7 data is not copied to another phone', () {
    const main = 'android/app/src/main';
    expect(
      read('$main/AndroidManifest.xml'),
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    final rules = read('$main/res/xml/data_extraction_rules.xml');
    for (final part in ['cloud-backup', 'device-transfer']) {
      expect(rules, contains('<$part>'));
    }
    for (final domain in ['root', 'file', 'database', 'sharedpref']) {
      expect('<exclude domain="$domain"'.allMatches(rules).length, 2);
    }
  });
}
