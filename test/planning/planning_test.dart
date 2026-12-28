import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/domain/capacity.dart';

import '../support/harness.dart';

Finder key(String k) => find.byKey(Key(k));

void main() {
  late Harness h;
  late Planner p;
  setUp(() {
    h = Harness();
    p = Planner(h.store);
  });

  Map<String, dynamic> today(int estimate, [Map<String, dynamic>? more]) => {
    'planned': '2026-12-28',
    'estimate': estimate,
    ...?more,
  };

  testWidgets('PLN-1 Honest Day warns when the day is overfull', (t) async {
    p.add('Big', today(300));
    p.add('Bigger', today(120));
    expect(p.load(p.day), 420);
    await h.start(t);
    expect(find.text('Over by 1h: 7h planned, 6h free'), findsOneWidget);
  });

  testWidgets('PLN-2 the morning plan shows capacity as you pick', (t) async {
    p.add('Report', {'estimate': 90});
    p.add('Mail', {'estimate': 30, 'deadline': '2026-12-29'});
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    await tapAndSettle(t, key('plan-morning'));
    expect(find.text('0m of 6h'), findsOneWidget);
    await tapAndSettle(t, key('pick-Report'));
    expect(find.text('1h 30m of 6h'), findsOneWidget);
    await tapAndSettle(t, find.text('Start the day'));
    expect(p.today(evening: false).map((x) => x.title), ['Report']);
  });

  testWidgets('PLN-3 calendar shows load and time blocks', (t) async {
    p.add('Standup', today(30, {'at': 600}));
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    await tapAndSettle(t, key('plan-calendar'));
    expect(find.text('30m'), findsOneWidget);
    await tapAndSettle(t, key('day-2026-12-28'));
    expect(find.text('10:00'), findsOneWidget);
    expect(find.text('Standup'), findsOneWidget);
  });

  testWidgets('PLN-4 board, matrix, timeline, table and one thing', (t) async {
    h.store.setSetting('mode', 'power');
    p.add('Alpha', today(30, {'priority': 1, 'deadline': '2026-12-29'}));
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    for (final view in ['board', 'matrix', 'timeline', 'table', 'one']) {
      await tapAndSettle(t, key('plan-$view'));
      expect(find.textContaining('Alpha'), findsWidgets, reason: view);
      await t.pageBack();
      await t.pumpAndSettle();
    }
  });

  test('PLN-5 what now fits time, energy and place, with reasons', () {
    p.add('Long', today(120));
    p.add('Desk', today(20, {'place': 'Desk'}));
    p.add('Call', {'estimate': 10, 'place': 'Phone', 'deadline': '2026-12-28'});
    final found = suggest(p.open(), p.day, minutes: 30, place: 'Phone');
    expect(found.first.$1.title, 'Call');
    expect(found.first.$2, contains('due today'));
    expect(found.map((e) => e.$1.title), isNot(contains('Long')));
  });

  test('PLN-6 three postponements make a task stuck', () {
    final t = p.add('Tax', today(30));
    for (var i = 1; i <= 3; i++) {
      p.update(t.id, {'planned': '2027-01-0$i'});
    }
    expect(p.stuck().single.id, t.id);
  });

  testWidgets('PLN-7 a task can carry an if-then cue', (t) async {
    final task = p.add('Stretch', today(10));
    await h.start(t);
    await tapAndSettle(t, find.text('Stretch'));
    await tapAndSettle(t, key('if-then'));
    await t.enterText(key('ask'), 'I make coffee');
    await tapAndSettle(t, find.text('OK'));
    expect(p.task(task.id)!.ifThen, 'I make coffee');
    expect(find.text('When I make coffee, I will do this.'), findsOneWidget);
  });

  test('PLN-8 a low-energy day keeps only deadlines and light tasks', () {
    p.add('Heavy', today(90));
    p.add('Due', today(90, {'deadline': '2026-12-28'}));
    p.add('Light', today(60, {'energy': 'low'}));
    p.add('Quick', today(10));
    p.lowEnergyDay();
    expect(p.today(evening: false).map((t) => t.title), [
      'Due',
      'Light',
      'Quick',
    ]);
  });

  test('PLN-9 shutdown rolls over and records the day', () {
    p.add('Open', today(30));
    p.shutdown('Good enough', 4);
    expect(p.tasks().single.planned, DateTime(2026, 12, 29));
    final entry = h.store.get('journal', '2026-12-28')!;
    expect((entry['text'], entry['mood']), ('Good enough', 4));
  });

  testWidgets('PLN-10 the weekly review walks every list', (t) async {
    p.add('Loose thought');
    final project = p.addProject('Stalled one');
    p.add('Idle', {'projectId': project.id});
    expect(p.stalled().single.name, 'Stalled one');
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    await tapAndSettle(t, key('plan-review'));
    for (final title in [
      'Inbox',
      'Slipped',
      'Stalled projects',
      'Waiting for',
      'Someday',
    ]) {
      expect(find.text(title), findsOneWidget);
      await tapAndSettle(t, key('next'));
    }
    expect(find.text('Review finished'), findsOneWidget);
  });

  test('PLN-11 goals progress with their projects', () {
    final a = p.addProject('Run');
    p.complete(p.add('5k', {'projectId': a.id}).id);
    p.add('10k', {'projectId': a.id});
    p.addGoal('Fit', 'Health', [a.id]);
    expect(p.goalProgress(p.store.all('goal').single), (1, 2));
  });
}
