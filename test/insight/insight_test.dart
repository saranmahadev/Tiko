import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/life.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/domain/insight.dart';

import '../support/harness.dart';

Finder key(String k) => find.byKey(Key(k));

void main() {
  late Harness h;
  late Planner p;
  setUp(() {
    h = Harness();
    p = Planner(h.store);
  });

  void timed(int estimate, int spent) {
    final t = p.add('T', {'estimate': estimate, 'spent': spent});
    p.complete(t.id);
  }

  test('INS-1 done against added, and time by project', () {
    final home = p.addProject('Home');
    p.complete(p.add('A', {'projectId': home.id, 'spent': 40}).id);
    p.add('B');
    expect(weekly(p.tasks(), p.day, weeks: 2).last, (added: 2, done: 1));
    expect(timeByProject(p), [('Home', 40)]);
  });

  test('INS-2 the estimate factor corrects capacity', () {
    for (var i = 0; i < 4; i++) {
      timed(10, 15);
    }
    expect(p.estimateFactor, 1);
    timed(10, 15);
    expect(p.estimateFactor, 1.5);
    p.add('Next', {'planned': '2026-12-28', 'estimate': 60});
    expect(p.load(p.day), 90);
  });

  test('INS-3 best hours come from completion times', () {
    for (final hour in [9, 9, 14]) {
      h.now = DateTime(2026, 12, 28, hour);
      p.complete(p.add('x').id);
    }
    expect(bestHours(p.tasks()).first, (9, 2));
  });

  testWidgets('INS-4 the life timeline mixes everything by day', (t) async {
    final life = Life(h.store);
    p.complete(p.add('Filed taxes').id);
    final read = life.addHabit('Read');
    life.mark(read, p.day, 1);
    life.logTime(null, 30);
    p.writeJournal(p.day, 'Calm', 4);
    await h.start(t);
    await tapAndSettle(t, key('tab-More'));
    await tapAndSettle(t, key('timeline'));
    for (final text in ['Filed taxes', 'Read', 'Focused 30m', 'Calm']) {
      expect(find.textContaining(text), findsOneWidget);
    }
  });

  testWidgets('INS-5 the year in review totals the year', (t) async {
    p.complete(p.add('A', {'spent': 90}).id);
    await h.start(t);
    await tapAndSettle(t, key('tab-More'));
    await tapAndSettle(t, key('year'));
    expect(find.text('1 task finished'), findsOneWidget);
    expect(find.text('1h 30m focused'), findsOneWidget);
  });

  testWidgets('INS-6 past tasks suggest project and duration', (t) async {
    final home = p.addProject('Home');
    p.add('Water the plants', {
      'projectId': home.id,
      'estimate': 15,
      'tags': ['chores'],
    });
    final s = suggestFields(p.tasks(), 'water balcony plants')!;
    expect((s.projectId, s.estimate), (home.id, 15));
    expect(s.tags, ['chores']);
    await h.start(t);
    await tapAndSettle(t, key('add'));
    await t.enterText(key('title'), 'Water the ferns and plants');
    await t.pumpAndSettle();
    await tapAndSettle(t, key('suggestion'));
    await tapAndSettle(t, key('save'));
    expect(p.tasks().last.projectId, home.id);
    expect(p.tasks().last.estimate, 15);
  });

  testWidgets('INS-7 a likely duplicate is pointed out', (t) async {
    p.add('Call the bank');
    expect(duplicateOf(p.tasks(), 'call bank')?.title, 'Call the bank');
    expect(duplicateOf(p.tasks(), 'call mum'), isNull);
    await h.start(t);
    await tapAndSettle(t, key('add'));
    await t.enterText(key('title'), 'Call the bank');
    await t.pumpAndSettle();
    expect(find.text('Already on your list: Call the bank'), findsOneWidget);
  });
}
