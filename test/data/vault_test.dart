import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/data/backup.dart';
import 'package:tiko/data/vault.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  late MemoryVault vault;
  late Snapshots snapshots;
  setUp(() {
    h = Harness();
    vault = MemoryVault();
    snapshots = Snapshots(h.store, vault, 'device key');
  });

  Future<List<String>> blobs() async => [
    for (final name in await vault.list())
      if (!name.endsWith('.tiko')) name,
  ];

  Future<void> days(int from, int to) async {
    for (var d = from; d <= to; d++) {
      h.now = DateTime(2027, 1, d, 9);
      await snapshots.takeIfDue();
      await snapshots.takeIfDue();
    }
  }

  test('DTA-6 seven daily snapshots, and nothing from an empty app', () async {
    await snapshots.takeIfDue();
    expect(await vault.list(), isEmpty);
    h.planner.add('Kept');
    await days(1, 9);
    expect(await snapshots.list(), hasLength(7));
    expect((await snapshots.list()).first, 'snapshot-2027-01-09.tiko');
    h.planner.add('Later');
    await snapshots.restore((await snapshots.list()).first);
    expect(h.planner.tasks().map((t) => t.title), ['Kept']);
    expect(await snapshots.list(), contains(Snapshots.beforeRestore));
    await snapshots.clear();
    expect(await vault.list(), isEmpty);
  });

  test('DTA-6 an attachment is stored once, encrypted', () async {
    final t = h.planner.add('Lease');
    final id = h.planner.attach(t.id, 'a.txt', utf8.encode('the terms'));
    await days(1, 7);
    expect(await blobs(), ['blob-$id']);
    final stored = await vault.read('blob-$id');
    expect(
      utf8.decode(stored, allowMalformed: true),
      isNot(contains('the terms')),
    );
    // Removed for good: it goes once no snapshot refers to it.
    h.planner.removeAttachment(id);
    await days(8, 13);
    expect(await blobs(), ['blob-$id']);
    await days(14, 14);
    expect(await blobs(), isEmpty);
  });

  test('DTA-6 a restore brings an attachment back', () async {
    final t = h.planner.add('Lease');
    final id = h.planner.attach(t.id, 'a.txt', utf8.encode('the terms'));
    await days(1, 1);
    h.planner.removeAttachment(id);
    h.store.db.removeBlob(id);
    await snapshots.restore('snapshot-2027-01-01.tiko');
    expect(h.db.blob(id), utf8.encode('the terms'));
  });

  test('DTA-7 a damaged snapshot or attachment changes nothing', () async {
    final t = h.planner.add('Lease');
    final id = h.planner.attach(t.id, 'a.txt', utf8.encode('the terms'));
    await days(1, 1);
    h.planner.add('Later');
    h.store.db.removeBlob(id);
    final good = await vault.read('blob-$id');
    await vault.write('blob-$id', utf8.encode('x' * good.length));
    await expectLater(
      snapshots.restore('snapshot-2027-01-01.tiko'),
      throwsA(isA<BackupError>()),
    );
    await vault.write('snapshot-2027-01-01.tiko', utf8.encode('junk'));
    await expectLater(
      snapshots.restore('snapshot-2027-01-01.tiko'),
      throwsA(isA<BackupError>()),
    );
    expect(h.planner.tasks(), hasLength(2));
    expect(await snapshots.list(), isNot(contains(Snapshots.beforeRestore)));
  });

  test('DTA-6 the file vault writes whole files only', () async {
    final dir = Directory.systemTemp.createTempSync('tiko');
    addTearDown(() => dir.deleteSync(recursive: true));
    final files = FileVault(Directory('${dir.path}/snapshots'));
    expect(await files.list(), isEmpty);
    await files.write('a.tiko', utf8.encode('one'));
    await files.write('../escape', utf8.encode('two'));
    File('${dir.path}/snapshots/half.part').writeAsStringSync('');
    expect((await files.list())..sort(), ['a.tiko', 'escape']);
    expect(await files.read('a.tiko'), utf8.encode('one'));
    await files.delete('a.tiko');
    expect(await files.list(), ['escape']);
  });
}
