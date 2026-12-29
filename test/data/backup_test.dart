import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/data/backup.dart';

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
}
