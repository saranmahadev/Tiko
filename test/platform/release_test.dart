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
}
