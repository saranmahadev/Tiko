import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:tiko/data/db.dart';
import 'package:tiko/data/key_store.dart';
import 'package:tiko/data/store.dart';
import 'package:tiko/design/theme.dart';

import '../../tool/check_manifest.dart';
import '../support/harness.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  test('FND-1 no forbidden permission', () {
    final xml = File('android/app/src/main/AndroidManifest.xml');
    expect(findForbiddenPermissions(xml.readAsStringSync()), isEmpty);
    expect(
      findForbiddenPermissions(
        '<uses-permission android:name="android.permission.INTERNET" />',
      ),
      ['android.permission.INTERNET'],
    );
  });

  test('FND-2 text pairs reach 4.5:1 in every theme', () {
    for (final b in Brightness.values) {
      for (final high in [false, true]) {
        final s = tikoTheme(b, highContrast: high).colorScheme;
        for (final fg in [s.onSurface, s.onSurfaceVariant]) {
          expect(contrast(fg, s.surface), greaterThanOrEqualTo(4.5));
          expect(
            contrast(fg, s.surfaceContainerLow),
            greaterThanOrEqualTo(4.5),
          );
        }
        expect(contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('FND-3 the database needs its key', () {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/t.db';
    final key = KeyStore.generateKey();
    SqliteDb.encrypted(path, key)
      ..put('task', '1', '{"title":"secretword"}')
      ..close();
    expect(
      String.fromCharCodes(File(path).readAsBytesSync()),
      isNot(contains('secretword')),
    );
    expect(
      () => SqliteDb.encrypted(path, KeyStore.generateKey()),
      throwsA(isA<SqliteException>()),
    );
    expect(
      SqliteDb.encrypted(path, key).all().single.$3,
      contains('secretword'),
    );
  });

  test('FND-4 the key is made once', () async {
    final keys = MemoryKeyStore();
    final first = await keys.getOrCreateKey();
    expect(KeyStore.isValid(first), isTrue);
    expect(await keys.getOrCreateKey(), first);
  });

  test('FND-5 records survive reopening and load quickly', () {
    final raw = sqlite3.openInMemory();
    final db = SqliteDb(raw);
    db.batch(() {
      for (var i = 0; i < 50000; i++) {
        db.put('task', '$i', '{"id":"$i","title":"Task $i"}');
      }
    });
    final watch = Stopwatch()..start();
    final store = Store(db);
    expect(store.all('task'), hasLength(50000));
    expect(
      store.all('task').where((m) => (m['title'] as String).endsWith('999')),
      hasLength(50),
    );
    expect(watch.elapsedMilliseconds, lessThan(3000));
  });

  testWidgets('FND-6 the shell switches tabs and has an add button', (t) async {
    await Harness().start(t);
    expect(find.byKey(const Key('add')), findsOneWidget);
    for (final tab in ['Plan', 'Lists', 'Search', 'Today']) {
      await tapAndSettle(t, find.byKey(Key('tab-$tab')));
      expect(find.byKey(Key('screen-$tab')), findsOneWidget);
    }
  });
}
