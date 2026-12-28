import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/domain/group.dart';
import 'package:tiko/domain/reminders.dart';
import 'package:tiko/domain/repeat.dart';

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

  test('VW-1 snooze to a chosen date and time', () {
    final t = p.add('Call');
    p.snoozeUntil(t.id, DateTime(2027, 1, 9, 17, 30));
    expect(notices(p.tasks(), p.now).single.at, DateTime(2027, 1, 9, 17, 30));
    expect(p.task(t.id)!.planned, DateTime(2027, 1, 9));
  });

  test('VW-2 one occurrence can change on its own', () {
    final t = p.add('Gym', {
      'planned': '2026-12-28',
      'repeat': const Repeat(unit: 'week').toDoc(),
    });
    p.editOccurrence(t.id, {'title': 'Gym, short', 'estimate': 20});
    expect(p.tasks().map((x) => (x.title, x.planned, x.repeat != null)), [
      ('Gym', DateTime(2027, 1, 4), true),
      ('Gym, short', DateTime(2026, 12, 28), false),
    ]);
  });

  test('VW-3 a fixed time zone keeps the instant', () {
    final t = p.add('Stand-up', {'planned': '2027-01-05', 'zone': 330});
    final at = reminderTime(t, {
      'from': 'planned',
      'days': 0,
      'at': 600,
    }, null)!;
    expect(at.toUtc(), DateTime.utc(2027, 1, 5, 4, 30));
  });

  test('VW-4 digests sum up the morning and evening', () {
    p.add('A', {'planned': '2026-12-29'});
    final found = digests(p.tasks(), p.now);
    expect(found.map((n) => (n.at, n.body)), [
      (DateTime(2026, 12, 29, 8), '1 planned today'),
      (DateTime(2026, 12, 29, 20), '1 still open'),
    ]);
  });

  testWidgets('VW-5 all tasks can be grouped and sorted', (t) async {
    final home = p.addProject('Home');
    p.add('b', {'projectId': home.id, 'priority': 2});
    p.add('a', {
      'priority': 1,
      'tags': ['x'],
    });
    final by = grouped(p.tasks(), 'project', 'title', p);
    expect(by.map((g) => (g.$1, g.$2.single.title)), [
      ('Home', 'b'),
      ('Inbox', 'a'),
    ]);
    await h.start(t);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, text('All tasks'));
    await tapAndSettle(t, text('Priority'));
    expect(text('Priority 1'), findsOneWidget);
  });

  testWidgets('VW-6 calendar has week, month and year', (t) async {
    p.add('Dentist', {'planned': '2026-12-30'});
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    await tapAndSettle(t, key('plan-calendar'));
    await tapAndSettle(t, text('Week'));
    expect(text('Dentist'), findsOneWidget);
    await tapAndSettle(t, text('Year'));
    expect(text('January'), findsOneWidget);
    await tapAndSettle(t, text('December'));
    expect(key('day-2026-12-30'), findsOneWidget);
  });

  testWidgets('VW-7 blocks drag and resize; events are private', (t) async {
    final task = p.add('Deep work', {
      'planned': '2026-12-28',
      'at': 480,
      'estimate': 60,
    });
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    await tapAndSettle(t, key('plan-calendar'));
    await tapAndSettle(t, key('day-2026-12-28'));
    final drag = await t.startGesture(t.getCenter(key('block-Deep work')));
    await t.pump(const Duration(seconds: 1));
    await drag.moveBy(const Offset(0, 60));
    await drag.up();
    await t.pumpAndSettle();
    expect(p.task(task.id)!.at, 540);
    await t.drag(key('resize-Deep work'), const Offset(0, 30));
    await t.pumpAndSettle();
    expect(p.task(task.id)!.estimate, greaterThan(60));
    p.addEvent('Lunch', p.day, 720, 45);
    expect(p.slipped(), isEmpty);
    p.shutdown('', null);
    expect(p.tasks().last.planned, p.day);
    p.update(task.id, {'planned': '2026-12-28'});
    h.now = DateTime(2026, 12, 29);
    expect(p.slipped().map((x) => x.title), ['Deep work']);
  });

  testWidgets('VW-8 the board groups by status, project or tag', (t) async {
    p.addProject('Home');
    p.add('Paint', {
      'tags': ['diy'],
    });
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    await tapAndSettle(t, key('plan-board'));
    expect(text('To do'), findsOneWidget);
    await tapAndSettle(t, text('Project'));
    expect(text('Home'), findsOneWidget);
    await tapAndSettle(t, text('Tag'));
    expect(text('#diy'), findsOneWidget);
  });

  testWidgets('VW-9 the timeline names what a task waits for', (t) async {
    final a = p.add('Permit', {'deadline': '2026-12-30'});
    p.add('Build', {
      'deadline': '2027-01-05',
      'blockedBy': [a.id],
    });
    h.store.setSetting('mode', 'power');
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    await tapAndSettle(t, key('plan-timeline'));
    expect(text('after Permit'), findsOneWidget);
  });

  testWidgets('VW-10 the week can start on Sunday', (t) async {
    h.store.setSetting('weekStart', '7');
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    await tapAndSettle(t, key('plan-calendar'));
    await tapAndSettle(t, text('Week'));
    expect(text('Week of 27 December'), findsOneWidget);
  });

  testWidgets('VW-11 the board can show sections', (t) async {
    final trip = p.addProject('Trip');
    p.updateProject(trip.id, {
      'sections': ['Before', 'After'],
    });
    p.add('Pack', {'projectId': trip.id, 'section': 'Before'});
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    await tapAndSettle(t, key('plan-board'));
    await tapAndSettle(t, text('Section'));
    expect(text('Before'), findsOneWidget);
    expect(text('No section'), findsOneWidget);
    expect(text('Pack'), findsOneWidget);
  });

  testWidgets('VW-12 filters are built by tapping', (t) async {
    p.add('Urgent', {'priority': 1});
    p.add('Calm');
    await h.start(t);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, text('Search'));
    await tapAndSettle(t, key('filter-Priority 1'));
    expect(text('Urgent'), findsOneWidget);
    expect(text('Calm'), findsNothing);
    await tapAndSettle(t, key('filter-Priority 1'));
    expect(t.widget<TextField>(key('query')).controller!.text, isEmpty);
  });

  test('VW-13 planning stays quick with many tasks', () {
    h.store.change('Many', () {
      for (var i = 0; i < 20000; i++) {
        h.store.put('task', {
          'id': 'm$i',
          'title': 't$i',
          'status': i.isEven ? 'done' : 'open',
          'planned': i < 400 ? '2026-12-28' : null,
          'estimate': 10,
          'spent': 10,
          'createdAt': 0,
        });
      }
    });
    final watch = Stopwatch()..start();
    final factor = p.factors();
    final all = p.tasks().toList();
    for (final task in all.take(2000)) {
      factor(task);
    }
    p.load(p.day);
    expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
  });
}
