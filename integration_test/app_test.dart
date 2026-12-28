import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/main.dart' as app;
import 'package:tiko/platform/device.dart';

Finder key(String k) => find.byKey(Key(k));

/// Waits for real time to pass; a device has no fake clock.
Future<void> until(WidgetTester t, Finder finder) async {
  for (var i = 0; i < 600 && finder.evaluate().isEmpty; i++) {
    await t.pump(const Duration(milliseconds: 500));
  }
  expect(finder, findsWidgets);
}

Future<void> tap(WidgetTester t, Finder finder) async {
  await until(t, finder);
  await t.ensureVisible(finder.first);
  await t.pump(const Duration(seconds: 1));
  await t.tap(finder.first);
  await t.pump(const Duration(seconds: 2));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('STB-19 the real app on a device', (t) async {
    // The Android side answers every call that needs no person.
    final device = AndroidDevice();
    debugPrint('E2E: start');
    await device.schedule(const []);
    await device.updateWidget(const ['One']);
    await device.setSecure(false);
    await device.biometricsAvailable();
    await device.takeLaunchAction();
    debugPrint('E2E: channel');
    for (final sound in [
      'add', 'complete', 'all_done', 'delete', 'undo', //
      'drop', 'snooze', 'start', 'finish', 'error',
    ]) {
      await device.feedback(sound, 'light');
    }
    for (final touch in ['tick', 'confirm', 'heavy', 'longPress', 'reject']) {
      await device.feedback(null, touch);
    }
    await device.ambient(true);
    await device.ambient(false);
    debugPrint('E2E: sounds');

    // The app itself, with its encrypted database.
    await app.main();
    await t.pump(const Duration(seconds: 5));
    debugPrint('E2E: app started');
    if (find.text('Get started').evaluate().isNotEmpty) {
      await tap(t, find.text('Get started'));
      await tap(t, find.text('Continue'));
    }
    final title = 'Device task ${DateTime.now().millisecondsSinceEpoch}';
    await tap(t, key('add'));
    await until(t, key('title'));
    await t.enterText(key('title'), title);
    await t.pump(const Duration(seconds: 1));
    await tap(t, key('save'));
    await until(t, find.text(title));
    debugPrint('E2E: added');
    await tap(t, key('check-$title'));
    debugPrint('E2E: done');
    for (final tab in ['Plan', 'Lists', 'More']) {
      await tap(t, key('tab-$tab'));
    }
    // The last entry on More can be below the screen.
    await t.scrollUntilVisible(
      key('settings'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tap(t, key('settings'));
    await t.scrollUntilVisible(
      find.text('Sounds'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    debugPrint('E2E: settings');
    expect(t.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 25)));
}
