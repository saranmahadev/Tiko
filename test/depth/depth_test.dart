import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/life.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/domain/insight.dart';
import 'package:tiko/domain/reminders.dart';

import '../support/harness.dart';

Finder key(String k) => find.byKey(Key(k));
Finder text(String t) => find.text(t);

void main() {
  late Harness h;
  late Planner p;
  setUp(() {
    h = Harness();
    p = Planner(h.store);
  });

  testWidgets('DEP-1 focus mode shows only the task, with sound', (t) async {
    p.add('Essay', {'planned': '2026-12-28'});
    await h.start(t);
    await tapAndSettle(t, text('Essay'));
    await tapAndSettle(t, key('focus'));
    await tapAndSettle(t, key('start'));
    await tapAndSettle(t, key('focus-mode'));
    expect(text('Essay'), findsOneWidget);
    expect(text('Logged'), findsNothing);
    await tapAndSettle(t, key('ambient'));
    expect(h.device.ambientOn, isTrue);
    await tapAndSettle(t, key('leave'));
    expect(h.device.ambientOn, isFalse);
  });

  test('DEP-2 a slipped task can shrink to a step', () {
    final big = p.add('Sort the garage', {'planned': '2026-12-20'});
    p.shrink(big.id, 'Clear one shelf');
    expect(p.slipped(), isEmpty);
    expect(p.today(evening: false).single.title, 'Clear one shelf');
    expect(p.subtasks(big.id), hasLength(1));
  });

  test('DEP-3 goals count habits too', () {
    final home = p.addProject('Run');
    p.complete(p.add('5k', {'projectId': home.id}).id);
    p.add('10k', {'projectId': home.id});
    final habit = Life(h.store).addHabit('Jog');
    Life(h.store).mark(habit, p.day, 1);
    p.addGoal('Fit', '', [home.id], [habit]);
    expect(p.goalShare(h.store.all('goal').single), 0.75);
  });

  test('DEP-4 an if-then cue can ring', () {
    p.add('Stretch', {'ifThen': 'I close the laptop', 'cueAt': 1080});
    final n = notices(p.tasks(), p.now).first;
    expect(
      (n.at, n.title, n.body),
      (DateTime(2026, 12, 28, 18), 'When I close the laptop', 'Stretch'),
    );
  });

  testWidgets('DEP-5 the month can be reviewed', (t) async {
    p.complete(p.add('A').id);
    await h.start(t);
    await tapAndSettle(t, key('tab-More'));
    await tapAndSettle(t, key('month'));
    expect(text('1 task finished'), findsOneWidget);
    await t.enterText(key('month-note'), 'Steady');
    await tapAndSettle(t, key('save'));
    expect(h.store.get('review', '2026-12')!['text'], 'Steady');
  });

  testWidgets('DEP-6 a suggested day can be accepted', (t) async {
    p.add('Meeting', {'planned': '2026-12-28', 'at': 600, 'estimate': 60});
    final report = p.add('Report', {'estimate': 60, 'priority': 1});
    final mail = p.add('Mail', {'estimate': 60});
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    await tapAndSettle(t, key('plan-suggest'));
    await tapAndSettle(t, text('Accept'));
    // From 09:30 now: nothing fits before 10:00, so work starts after it.
    expect(p.task(report.id)!.at, 660);
    expect(p.task(mail.id)!.at, 720);
    expect(p.task(mail.id)!.planned, DateTime(2026, 12, 28));
  });

  test('DEP-7 steps come from similar past work', () {
    final trip = p.add('Plan Goa trip');
    p.add('Book train', {'parentId': trip.id});
    p.add('Pack', {'parentId': trip.id});
    final next = p.add('Plan Pune trip');
    expect(suggestSteps(p.tasks(), next), ['Book train', 'Pack']);
    expect(suggestSteps(p.tasks(), p.add('Buy milk')), isEmpty);
  });

  testWidgets('DEP-8 rewards are quiet and off by default', (t) async {
    p.add('Only one', {'planned': '2026-12-28'});
    await h.start(t);
    await tapAndSettle(t, key('check-Only one'));
    expect(text('Done: Only one'), findsOneWidget);
    h.store.undo();
    h.store.setSetting('rewards', 'yes');
    await t.pumpAndSettle();
    await tapAndSettle(t, key('check-Only one'));
    expect(text('Today is clear. Well done.'), findsOneWidget);
  });

  test('DEP-9 estimates are corrected per project', () {
    final slow = p.addProject('Paperwork');
    for (var i = 0; i < 5; i++) {
      p.complete(
        p.add('s', {'projectId': slow.id, 'estimate': 10, 'spent': 20}).id,
      );
      p.complete(p.add('o', {'estimate': 10, 'spent': 10}).id);
      p.complete(p.add('o2', {'estimate': 10, 'spent': 10}).id);
    }
    final form = p.add('Form', {
      'projectId': slow.id,
      'planned': '2026-12-28',
      'estimate': 30,
    });
    expect(p.factorFor(form), 2);
    expect(p.load(p.day), 60);
  });

  test('DEP-10 time is totalled by area', () {
    final a = p.addProject('Tax', area: 'Money');
    p.add('x', {'projectId': a.id, 'spent': 25});
    p.add('y', {'spent': 5});
    expect(timeByArea(p), [('Money', 25), ('No area', 5)]);
  });

  testWidgets('DEP-11 spaces keep work and home apart', (t) async {
    final work = p.addProject('Ship', fields: {'space': 'Work'});
    final home = p.addProject('Flat', fields: {'space': 'Home'});
    p.add('Deploy', {'projectId': work.id, 'planned': '2026-12-28'});
    p.add('Sweep', {'projectId': home.id, 'planned': '2026-12-28'});
    await h.start(t);
    expect(text('Sweep'), findsOneWidget);
    await tapAndSettle(t, key('space-Work'));
    expect(text('Sweep'), findsNothing);
    expect(text('Deploy'), findsOneWidget);
    p.setFreeMinutes(480);
    expect(p.freeMinutes, 480);
    h.store.setSetting('space', 'Home');
    expect(p.freeMinutes, 360);
  });
}
