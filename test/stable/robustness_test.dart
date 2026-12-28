import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:tiko/data/backup.dart';
import 'package:tiko/data/db.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/data/store.dart';
import 'package:tiko/data/transfer.dart';
import 'package:tiko/domain/reminders.dart';

import '../support/harness.dart';

String snapshot(Store s) {
  final kinds = s.kinds.where((k) => k != 'setting').toList()..sort();
  return jsonEncode(
    {
      for (final k in kinds)
        k: [for (final d in s.all(k)) jsonEncode(d)]..sort(),
    }..removeWhere((_, v) => v.isEmpty),
  );
}

/// One random thing a person might do.
void act(Planner p, Random r) {
  final tasks = p.tasks().toList();
  final title = [
    'a',
    'Bill',
    '=1+1',
    'é 🔥',
    '  x  ',
    'long ' * 50,
  ][r.nextInt(6)];
  String day() =>
      '202${6 + r.nextInt(2)}-${'${1 + r.nextInt(12)}'.padLeft(2, '0')}'
      '-${'${1 + r.nextInt(28)}'.padLeft(2, '0')}';
  if (tasks.isEmpty || r.nextInt(5) == 0) {
    p.add(title, {
      if (r.nextBool()) 'planned': day(),
      if (r.nextInt(3) == 0) 'deadline': day(),
      if (r.nextInt(4) == 0)
        'repeat': {
          'unit': ['day', 'week', 'month', 'year'][r.nextInt(4)],
          'every': 1 + r.nextInt(3),
          if (r.nextBool()) 'left': 1 + r.nextInt(3),
        },
      if (r.nextInt(4) == 0 && tasks.isNotEmpty)
        'parentId': tasks[r.nextInt(tasks.length)].id,
      if (r.nextInt(5) == 0)
        'reminders': [
          {'from': 'planned', 'days': 0, 'at': 540},
        ],
    });
    return;
  }
  final t = tasks[r.nextInt(tasks.length)];
  switch (r.nextInt(9)) {
    case 0:
      p.complete(t.id);
    case 1:
      p.complete(t.id, done: false);
    case 2:
      p.delete(t.id);
    case 3:
      p.skip(t.id);
    case 4:
      p.snooze(t.id, Snooze.values[r.nextInt(Snooze.values.length)]);
    case 5:
      p.update(t.id, {'title': title, 'planned': r.nextBool() ? day() : null});
    case 6:
      p.editOccurrence(t.id, {'title': title});
    case 7:
      p.lowEnergyDay();
    default:
      p.freshStart({
        for (final s in p.slipped())
          s.id: ['today', 'later', 'someday', 'drop'][r.nextInt(4)],
      });
  }
}

void main() {
  test('STB-18 random use keeps the data whole', () async {
    for (var seed = 0; seed < 40; seed++) {
      final r = Random(seed);
      final h = Harness();
      final p = Planner(h.store);
      for (var i = 0; i < 60; i++) {
        final before = snapshot(h.store);
        act(p, r);
        if (r.nextInt(6) == 0) {
          if (snapshot(h.store) != before) h.store.undo();
          expect(snapshot(h.store), before, reason: 'undo, seed $seed step $i');
        }
        // Every view of the data must still answer.
        p.today(evening: false);
        p.slipped();
        p.inbox();
        p.load(p.day);
        notices(p.tasks(), p.now);
      }
      for (final f in Format.values) {
        exportAs(p, f);
      }
      if (seed % 10 == 0) {
        final other = Harness().store;
        await restoreBackup(
          other,
          await makeBackup(h.store, 'horse staple', rounds: 2),
          'horse staple',
        );
        expect(
          snapshot(other),
          snapshot(h.store),
          reason: 'backup, seed $seed',
        );
      }
    }
  });

  test('STB-17 data survives a restart on disk', () {
    final dir = Directory.systemTemp.createTempSync('tiko');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/tiko.db';
    Store open() => Store(SqliteDb.encrypted(path, 'a1' * 32));
    final first = open();
    final p = Planner(first);
    final t = p.add('Persist', {'planned': '2026-12-28'});
    first.setSetting('mode', 'simple');
    first.db.putBlob('b', utf8.encode('bytes'));
    first.db.close();
    final again = open();
    expect(Planner(again).task(t.id)!.title, 'Persist');
    expect(again.setting('mode'), 'simple');
    expect(again.db.blob('b'), utf8.encode('bytes'));
    again.db.close();
    // Unreadable without the key.
    expect(
      () => sqlite3.open(path).select('SELECT * FROM doc'),
      throwsA(isA<SqliteException>()),
    );
  });
}
