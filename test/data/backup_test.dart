import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/data/backup.dart';
import 'package:tiko/data/secret.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

  test('DTA-1 an encrypted backup restores everything', () async {
    final t = h.planner.add('Secret plan');
    final file = h.planner.attach(t.id, 'a.txt', utf8.encode('the terms'));
    h.store.setSetting('lock.pin', 'phone-only');
    final backup = await makeBackup(h.store, 'horse staple', rounds: 2);
    expect(String.fromCharCodes(backup), isNot(contains('Secret plan')));

    final other = Harness();
    other.store.setSetting('lock.pin', 'its-own');
    await expectLater(readBackup(backup, 'wrong'), throwsA(isA<BackupError>()));
    applyBackup(other.store, await readBackup(backup, 'horse staple'));
    expect(other.planner.tasks().single.title, 'Secret plan');
    expect(other.db.blob(file), utf8.encode('the terms'));
    // The lock belongs to the phone.
    expect(other.store.setting('lock.pin'), 'its-own');
  });

  test('DTA-1 junk and crafted files are refused', () async {
    for (final junk in [
      'junk',
      '{"tiko":1}',
      'TIKO\nnot json\n',
      'TIKO\n{"version":1,"rounds":999999999,"salt":""}\nx',
      'TIKO\n{"version":2}\n',
    ]) {
      await expectLater(
        readBackup(utf8.encode(junk), 'x'),
        throwsA(isA<BackupError>()),
        reason: junk,
      );
    }
  });

  test('DTA-10 a backup leaves out removed files', () async {
    final task = h.planner.add('Docs');
    final kept = h.planner.attach(task.id, 'a', utf8.encode('kept'));
    final gone = h.planner.attach(task.id, 'b', utf8.encode('gone'));
    h.planner.removeAttachment(gone);
    final back = await readBackup(
      await makeBackup(h.store, 'passphrase', rounds: 2),
      'passphrase',
    );
    expect(back.blobs.keys, [kept]);
  });

  test('DTA-10 a backup with a record without an id is refused', () async {
    final records = utf8.encode('{"task":[{"title":"no id"}]}');
    final salt = randomSalt();
    final file = [
      ...utf8.encode(
        'TIKO\n{"version":1,"rounds":2,"salt":"${base64Encode(salt)}"}\n',
      ),
      ...await seal([
        ...[0, 0, 0, records.length],
        ...records,
      ], await deriveKey('p', salt, 2)),
    ];
    await expectLater(
      readBackup(file, 'p'),
      throwsA(
        isA<BackupError>().having((e) => e.message, 'why', contains('damaged')),
      ),
    );
  });
}
