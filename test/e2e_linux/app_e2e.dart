import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:tiko/app/deps.dart';
import 'package:tiko/app/tiko_app.dart';
import 'package:tiko/data/db.dart';
import 'package:tiko/data/store.dart';
import 'package:tiko/data/vault.dart';

import '../support/fake_device.dart';

const secret =
    '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';

Finder key(String k) => find.byKey(Key(k));
Finder text(String s) => find.text(s);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final dir = Directory.systemTemp.createTempSync('tiko');
  final path = p.join(dir.path, 'tiko.db');
  final device = FakeDevice();
  late SqliteDb db;
  late Deps deps;

  Future<void> launch(WidgetTester t) async {
    // The welcome screen never stops moving, so nothing would settle.
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    db = SqliteDb.encrypted(path, secret);
    final store = Store(db, clock: () => DateTime(2026, 12, 28, 9, 30));
    deps = Deps(
      store: store,
      device: device,
      pinRounds: 1000,
      snapshots: Snapshots(
        store,
        FileVault(Directory(p.join(dir.path, 'snapshots'))),
        secret,
      ),
    );
    await t.pumpWidget(TikoApp(key: UniqueKey(), deps: deps));
    await t.pumpAndSettle();
  }

  Future<void> quit(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pumpAndSettle();
    db.close();
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    if (f.evaluate().isEmpty) {
      await t.scrollUntilVisible(
        f,
        200,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .last,
      );
    }
    await t.ensureVisible(f.first);
    await t.pump();
    await t.tap(f.first);
    await t.pumpAndSettle();
  }

  Future<void> type(WidgetTester t, Finder f, String s) async {
    await t.enterText(f, s);
    await t.pumpAndSettle();
  }

  Future<void> passphrase(WidgetTester t, String s) async {
    await type(t, find.byType(TextField).last, s);
    await tap(t, text('OK'));
  }

  testWidgets('STB-18 the real app from first launch to restore', (t) async {
    await launch(t);
    await tap(t, key('start'));

    await tap(t, key('add'));
    await type(t, key('title'), 'Water plants');
    await tap(t, key('pill-remind'));
    await tap(t, text('Evening'));
    await tap(t, key('save'));
    expect(text('Water plants'), findsOneWidget);
    expect(device.scheduled, isNotEmpty);

    // A restart keeps everything, and the file on disk is not readable.
    await quit(t);
    final raw = File(path).readAsBytesSync();
    expect(String.fromCharCodes(raw).contains('Water plants'), isFalse);
    expect(String.fromCharCodes(raw.take(15)), isNot('SQLite format 3'));
    await launch(t);
    expect(text('Water plants'), findsOneWidget);

    // Save a backup, add more, then restore.
    await tap(t, find.byTooltip('Settings'));
    await tap(t, text('Backup and restore'));
    await tap(t, key('back-up'));
    await passphrase(t, 'secretpass1');
    await passphrase(t, 'secretpass1');
    expect(device.saved.keys, contains('tiko.backup'));
    deps.planner.add('Added later');
    await t.pumpAndSettle();
    device.picked = device.saved['tiko.backup'];
    await tap(t, text('Restore a backup'));
    await passphrase(t, 'secretpass1');
    await tap(t, text('Replace'));
    // Unlocking the backup takes real time.
    for (var i = 0; i < 100 && deps.planner.tasks().length > 1; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(deps.planner.tasks().map((x) => x.title), ['Water plants']);

    // What was replaced can be brought back from the snapshots.
    await tap(t, text('Daily snapshots'));
    // The list comes from disk, so give it real time.
    for (var i = 0; i < 40; i++) {
      if (text('Before the last restore').evaluate().isNotEmpty) break;
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(text('Before the last restore'), findsOneWidget);
    expect(t.takeException(), isNull);
    await quit(t);
    dir.deleteSync(recursive: true);
  });
}
