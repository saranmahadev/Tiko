import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('UI-7 the logo is on the icon and launch screen', () {
    String res(String f) =>
        File('android/app/src/main/res/$f').readAsStringSync();
    expect(
      res('drawable/ic_launcher_foreground.xml'),
      contains('M208,262L244,298L328,196'),
    );
    expect(
      res('mipmap-anydpi-v26/ic_launcher.xml'),
      contains('ic_launcher_monochrome'),
    );
    for (final f in ['values-v31', 'values-night-v31']) {
      expect(res('$f/styles.xml'), contains('windowSplashScreenBackground'));
    }
  });
}
