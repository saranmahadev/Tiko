import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/life.dart';
import 'package:tiko/data/planner.dart';

import '../support/harness.dart';

Finder key(String k) => find.byKey(Key(k));

void main() {
  late Harness h;
  late Planner p;
  late Life life;
  setUp(() {
    h = Harness();
    p = Planner(h.store);
    life = Life(h.store);
  });

  testWidgets('FOC-1 sessions add their time to the task', (t) async {
    final task = p.add('Essay', {'planned': '2026-12-28'});
    await h.start(t);
    await tapAndSettle(t, find.text('Essay'));
    await tapAndSettle(t, key('focus'));
    for (final mode in ['Pomodoro', 'Custom', 'Stopwatch']) {
      expect(find.text(mode), findsOneWidget);
    }
    await tapAndSettle(t, key('start'));
    h.now = h.now.add(const Duration(minutes: 25));
    await tapAndSettle(t, key('stop'));
    expect(p.task(task.id)!.spent, 25);
    expect(life.sessions().single['minutes'], 25);
  });

  test('FOC-2 logged time can be corrected', () {
    final task = p.add('Essay');
    life.logTime(task.id, 25);
    life.editSession(life.sessions().single['id'] as String, 40);
    expect(p.task(task.id)!.spent, 40);
  });

  test('FOC-3 habits measure yes, counts or minutes, daily or weekly', () {
    final water = life.addHabit('Water', measure: 'count', target: 8);
    life.mark(water, p.day, 7);
    expect(life.met(life.habit(water), p.day), isFalse);
    life.mark(water, p.day, 8);
    expect(life.met(life.habit(water), p.day), isTrue);
    final gym = life.addHabit('Gym', perWeek: 2);
    life.mark(gym, DateTime(2026, 12, 22), 1);
    life.mark(gym, DateTime(2026, 12, 24), 1);
    expect(life.streak(life.habit(gym)), 1);
  });

  test('FOC-4 rest days keep the streak and the rate is shown', () {
    final id = life.addHabit('Read');
    for (final d in [24, 25, 27, 28]) {
      life.mark(id, DateTime(2026, 12, d), 1);
    }
    expect(life.streak(life.habit(id)), 2);
    life.rest(id, DateTime(2026, 12, 26));
    expect(life.streak(life.habit(id)), 4);
    expect(life.rate(life.habit(id)), 1.0);
  });

  testWidgets('FOC-5 a routine walks its steps with a timer', (t) async {
    life.addRoutine('Morning', [('Water', 1), ('Stretch', 5)]);
    await h.start(t);
    await tapAndSettle(t, key('tab-More'));
    await tapAndSettle(t, key('routines'));
    await tapAndSettle(t, find.text('Morning'));
    expect(find.text('Water'), findsOneWidget);
    expect(find.text('01:00'), findsOneWidget);
    await tapAndSettle(t, key('next'));
    expect(find.text('Stretch'), findsOneWidget);
    await tapAndSettle(t, key('next'));
    expect(find.text('Routine done'), findsOneWidget);
  });

  testWidgets('FOC-6 the journal holds a mood and what was done', (t) async {
    p.complete(p.add('Shipped it').id);
    await h.start(t);
    await tapAndSettle(t, key('tab-More'));
    await tapAndSettle(t, key('journal'));
    await t.enterText(key('entry'), 'A fine day');
    await tapAndSettle(t, find.text('Good'));
    await tapAndSettle(t, key('save'));
    final entry = p.journal(p.day)!;
    expect((entry['text'], entry['mood']), ('A fine day', 4));
    expect(find.textContaining('Shipped it'), findsOneWidget);
  });
}
