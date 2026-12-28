import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/domain/outline.dart';

import '../support/harness.dart';

void main() {
  testWidgets('TSK-1 guided entry needs only a title', (t) async {
    final h = Harness();
    await h.start(t);
    await tapAndSettle(t, find.byKey(const Key('add')));
    await t.enterText(find.byKey(const Key('title')), 'Call the bank');
    for (final choice in ['Tomorrow', '30 min', 'No project', 'Urgent']) {
      await tapAndSettle(t, find.text(choice));
    }
    await tapAndSettle(t, find.byKey(const Key('save')));
    final task = Planner(h.store).tasks().single;
    expect(task.title, 'Call the bank');
    expect(task.planned, DateTime(2026, 12, 29));
    expect(task.estimate, 30);
    expect(task.priority, 1);
  });

  testWidgets('TSK-2 a bill form asks for amount and repeats monthly', (
    t,
  ) async {
    final h = Harness();
    await h.start(t);
    await tapAndSettle(t, find.byKey(const Key('add')));
    await tapAndSettle(t, find.text('Form'));
    await tapAndSettle(t, find.text('Bill'));
    await t.enterText(find.byKey(const Key('title')), 'Electricity');
    await t.enterText(find.byKey(const Key('amount')), '1840');
    await tapAndSettle(t, find.byKey(const Key('save')));
    final task = Planner(h.store).tasks().single;
    expect(task.custom['Amount'], '1840');
    expect(task.repeat, isNotNull);
    expect(task.deadline, isNotNull);
  });

  testWidgets('TSK-3 the detail form edits every basic field', (t) async {
    final h = Harness();
    final planner = Planner(h.store);
    final task = planner.add('Tax summary');
    await h.start(t);
    planner.update(task.id, {'planned': '2026-12-28'});
    await t.pumpAndSettle();
    await tapAndSettle(t, find.text('Tax summary'));
    await tapAndSettle(t, find.byKey(const Key('edit')));
    await t.enterText(find.byKey(const Key('notes')), 'Form 16');
    await t.enterText(find.byKey(const Key('tags')), 'money, work/tax');
    for (final c in ['High', 'Desk', 'Waiting']) {
      await tapAndSettle(t, find.text(c));
    }
    await tapAndSettle(t, find.byKey(const Key('save')));
    final saved = planner.task(task.id)!;
    expect(saved.notes, 'Form 16');
    expect(saved.tags, ['money', 'work/tax']);
    expect(
      (saved.energy, saved.place, saved.status),
      ('high', 'Desk', 'waiting'),
    );
  });

  test('TSK-4 bulk add makes subtasks from indented lines', () {
    final lines = parseOutline('Book car\n\nTrip\n   trains\n\tstay\nEmail');
    expect(lines.map((l) => (l.title, l.child)), [
      ('Book car', false),
      ('Trip', false),
      ('trains', true),
      ('stay', true),
      ('Email', false),
    ]);
    final planner = Planner(Harness().store);
    planner.addOutline('Trip\n  trains\n  stay');
    final trip = planner.inbox().single;
    expect(planner.subtasks(trip.id), hasLength(2));
  });

  test('TSK-5 unsorted tasks wait in the inbox', () {
    final p = Planner(Harness().store);
    final a = p.add('Desk');
    p.add('Planned', {'planned': '2026-12-28'});
    p.add('Filed', {'projectId': p.addProject('Home').id});
    expect(p.inbox().map((t) => t.id), [a.id]);
    p.update(a.id, {'someday': true});
    expect(p.inbox(), isEmpty);
  });

  test('TSK-6 completing a parent completes its subtasks', () {
    final p = Planner(Harness().store);
    final parent = p.add('Trip');
    final a = p.add('Trains', {'parentId': parent.id});
    p.add('Stay', {'parentId': parent.id});
    p.complete(a.id);
    expect(p.progress(parent.id), (1, 2));
    p.complete(parent.id);
    expect(p.progress(parent.id), (2, 2));
    p.complete(parent.id, done: false);
    expect(p.task(parent.id)!.done, isFalse);
  });

  test('TSK-7 projects group tasks under areas', () {
    final p = Planner(Harness().store);
    final project = p.addProject('Money', area: 'Personal');
    p.add('Tax', {'projectId': project.id});
    expect(p.projects().single.area, 'Personal');
    expect(p.inProject(project.id), hasLength(1));
  });

  test('TSK-8 today holds what is planned or due, evening apart', () {
    final p = Planner(Harness().store);
    p.add('Day', {'planned': '2026-12-28'});
    p.add('Night', {'planned': '2026-12-28', 'evening': true});
    p.add('Due', {'deadline': '2026-12-28'});
    p.add('Slipped', {'planned': '2026-12-20'});
    p.add('Later', {'planned': '2026-12-30'});
    expect(p.today(evening: false).map((t) => t.title), ['Day', 'Due']);
    expect(p.today(evening: true).map((t) => t.title), ['Night']);
  });
}
