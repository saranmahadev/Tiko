import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/data/backup.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/data/store.dart';
import 'package:tiko/data/transfer.dart';
import 'package:tiko/domain/reminders.dart';
import 'package:tiko/domain/repeat.dart';

import '../support/harness.dart';

/// Every record, in an order that does not matter.
String contents(Store s) {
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
  final lists = p.lists();
  final title = [
    'a',
    'Bill',
    '=1+1',
    'é 🔥',
    '  x  ',
    'long ' * 50,
  ][r.nextInt(6)];
  DateTime day() =>
      DateTime(2026 + r.nextInt(2), 1 + r.nextInt(12), 1 + r.nextInt(28));
  T? sometimes<T>(T value) => r.nextInt(3) == 0 ? value : null;
  if (tasks.isEmpty || r.nextInt(5) == 0) {
    p.add(
      title,
      date: sometimes(day()),
      remindAt: sometimes(540),
      priority: r.nextInt(4),
      repeat: sometimes(
        Repeat(unit: RepeatUnit.values[r.nextInt(4)], every: 1 + r.nextInt(3)),
      ),
      listId: lists.isEmpty ? null : sometimes(lists.first.id),
      parentId: tasks.isEmpty
          ? null
          : sometimes(tasks[r.nextInt(tasks.length)].id),
    );
    return;
  }
  final t = tasks[r.nextInt(tasks.length)];
  switch (r.nextInt(9)) {
    case 0:
      p.complete(t.id);
    case 1:
      p.reopen(t.id);
    case 2:
      p.delete(t.id);
    case 3:
      if (p.trash().isNotEmpty) p.recover(p.trash().first.id);
    case 4:
      p.move(t.id, r.nextBool() ? null : p.today);
    case 5:
      p.rename(t.id, title);
    case 6:
      lists.length < 3 ? p.addList(title) : p.deleteList(lists.last.id);
    case 7:
      if (lists.isNotEmpty) p.file(t.id, lists.first.id);
    default:
      p.setReminder(t.id, sometimes(600));
  }
}

void main() {
  test('STO-6 random use keeps the data whole', () async {
    for (var seed = 0; seed < 40; seed++) {
      final r = Random(seed);
      final h = Harness();
      final p = h.planner;
      for (var i = 0; i < 60; i++) {
        final before = contents(h.store);
        act(p, r);
        if (r.nextInt(6) == 0) {
          if (contents(h.store) != before) h.store.undo();
          expect(contents(h.store), before, reason: 'undo, seed $seed step $i');
        }
        // Every view of the data must still answer.
        p.dueToday();
        p.overdue();
        p.inbox();
        p.log();
        notices(p.tasks(), p.now);
        // Nothing points at what is gone.
        for (final t in p.tasks()) {
          expect(
            t.listId == null || p.list(t.listId) != null,
            isTrue,
            reason: 'list, seed $seed step $i',
          );
          expect(
            t.parentId == null || p.task(t.parentId!) != null,
            isTrue,
            reason: 'parent, seed $seed step $i',
          );
        }
      }
      for (final f in Format.values) {
        exportAs(p, f);
      }
      if (seed % 10 == 0) {
        final other = Harness().store;
        final file = await makeBackup(h.store, 'horse staple', rounds: 2);
        applyBackup(other, await readBackup(file, 'horse staple'));
        expect(
          contents(other),
          contents(h.store),
          reason: 'backup, seed $seed',
        );
      }
    }
  });
}
