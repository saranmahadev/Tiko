import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/data/backup.dart';
import 'package:tiko/data/secret.dart';

import '../support/harness.dart';

void main() {
  int ms(void Function() body) {
    final watch = Stopwatch()..start();
    body();
    return watch.elapsedMilliseconds;
  }

  test('STO-7 ten thousand tasks stay quick', () {
    final h = Harness();
    final p = h.planner;
    h.store.replaceAll({
      'task': [
        for (var i = 0; i < 10000; i++)
          {
            'id': 't$i',
            'title': 'Task $i',
            'date': '2026-12-${'${1 + i % 28}'.padLeft(2, '0')}',
            if (i % 5 == 0) 'parentId': 't${i + 1}',
          },
      ],
    });
    // A screen asks many times between changes.
    final asking = ms(() {
      for (var i = 0; i < 200; i++) {
        p.dueToday();
        p.on(DateTime(2026, 12, 29));
        p.overdue().length;
        p.progress('t$i');
      }
    });
    expect(asking, lessThan(2000));
    final ids = [for (var i = 0; i < 1000; i++) 't${i * 5 + 1}'];
    expect(ms(() => p.completeAll(ids)), lessThan(2000));
    expect(ms(() => p.deleteAll(ids)), lessThan(2000));
    expect(p.trash(), hasLength(2000));
    h.store.undo();
    expect(p.trash(), isEmpty);
  });

  test('STO-8 heavy work runs apart and gives the same answer', () async {
    final salt = randomSalt();
    final apart = await deriveKey('pass', salt, 20000);
    final again = await deriveKey('pass', salt, 20000);
    expect(await apart.extractBytes(), await again.extractBytes());
    final large = List.generate(600000, (i) => i % 251);
    final sealed = await seal(large, apart);
    expect(await open(sealed, again), large);
    await expectLater(
      open(sealed, await deriveKey('other', salt, 2)),
      throwsA(anything),
    );
    final h = Harness();
    h.planner.add('x', notes: 'y' * 400000);
    final file = await makeBackup(h.store, 'horse staple', rounds: 20000);
    final back = await readBackup(file, 'horse staple');
    expect(back.docs['task'], hasLength(1));
    await expectLater(
      readBackup(file, 'wrong horse'),
      throwsA(
        isA<BackupError>().having(
          (e) => e.message,
          'm',
          contains('passphrase'),
        ),
      ),
    );
  });
}
