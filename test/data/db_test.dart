import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:tiko/data/db.dart';
import 'package:tiko/data/key_store.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/data/store.dart';

void main() {
  late Directory dir;
  late String path;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('tiko');
    path = '${dir.path}/tiko.db';
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('STO-1 the database needs its key', () {
    final key = KeyStore.generateKey();
    final first = Store(SqliteDb.encrypted(path, key));
    final t = Planner(first).add('secretword');
    first.setSetting('theme', 'dark');
    first.db.putBlob('b', utf8.encode('bytes'));
    first.db.close();
    expect(
      String.fromCharCodes(File(path).readAsBytesSync()),
      isNot(contains('secretword')),
    );
    expect(
      () => SqliteDb.encrypted(path, KeyStore.generateKey()),
      throwsA(isA<SqliteException>()),
    );
    expect(
      () => sqlite3.open(path).select('SELECT * FROM doc'),
      throwsA(isA<SqliteException>()),
    );
    expect(() => SqliteDb.encrypted(path, "x' --"), throwsArgumentError);
    final again = Store(SqliteDb.encrypted(path, key));
    expect(Planner(again).task(t.id)!.title, 'secretword');
    expect(again.setting('theme'), 'dark');
    expect(again.db.blob('b'), utf8.encode('bytes'));
    again.db.close();
  });

  test('STO-2 the key is made once and never replaced', () async {
    final keys = MemoryKeyStore();
    final first = await keys.getOrCreateKey();
    expect(KeyStore.isValid(first), isTrue);
    expect(await keys.getOrCreateKey(), first);
    await keys.write('damaged');
    await expectLater(keys.getOrCreateKey(), throwsStateError);
    expect(await keys.read(), 'damaged');
  });

  test('STO-3 records survive reopening and load quickly', () {
    final db = SqliteDb(sqlite3.openInMemory());
    db.batch(() {
      for (var i = 0; i < 50000; i++) {
        db.put('task', '$i', '{"id":"$i","title":"Task $i"}');
      }
    });
    final watch = Stopwatch()..start();
    final store = Store(db);
    expect(store.all('task'), hasLength(50000));
    expect(watch.elapsedMilliseconds, lessThan(3000));
  });
}
