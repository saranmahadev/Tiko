import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('STORE-7 the app ID', () {
    expect(
      File('android/app/build.gradle.kts').readAsStringSync(),
      contains('applicationId = "in.saranmahadev.tiko"'),
    );
    final shortcuts = File('android/app/src/main/res/xml/shortcuts.xml')
        .readAsStringSync();
    final targets = RegExp('targetPackage="([^"]+)"').allMatches(shortcuts);
    expect(targets, isNotEmpty);
    expect(targets.map((m) => m[1]).toSet(), {'in.saranmahadev.tiko'});
  });
}
