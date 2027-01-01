import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/app/licences.dart';

import '../support/harness.dart';

void main() {
  testWidgets('STORE-2 STORE-5 Settings opens the policy and the licences', (
    t,
  ) async {
    final h = Harness();
    await h.start(t);
    await tapAndSettle(t, tip('Settings'));
    await tapAndSettle(t, text('Privacy policy'));
    expect(h.device.opened, ['https://tiko.saranmahadev.in/privacy.html']);
    expect(has('tiko.saranmahadev.in'), findsOneWidget);
    await tapAndSettle(t, text('Open-source licences'));
    expect(find.byType(LicensePage), findsOneWidget);
  });

  test('STORE-5 the typefaces have their licences', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    registerAppLicences();
    final all = await LicenseRegistry.licenses.toList();
    for (final font in ['Manrope', 'OpenDyslexic']) {
      final licence = all.firstWhere((l) => l.packages.contains(font));
      expect(
        licence.paragraphs.map((p) => p.text).join(' ').toUpperCase(),
        contains('SIL OPEN FONT LICENSE'),
      );
    }
  });
}
