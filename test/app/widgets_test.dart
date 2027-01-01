import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/app/widget_actions.dart';
import 'package:tiko/domain/repeat.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

  Map<String, dynamic> shown() =>
      jsonDecode(h.device.widgets) as Map<String, dynamic>;
  List<String> titles(Object? part) => [
    for (final t in (part! as Map)['tasks'] as List<Object?>)
      (t! as Map)['title'] as String,
  ];

  testWidgets('WGT-1 today in order, with the count done', (t) async {
    await h.start(t);
    h.planner.add('Later', date: h.today);
    h.planner.add('Urgent', date: h.today, priority: 1);
    h.planner.add('Evening', date: h.today, remindAt: 1080);
    h.planner.add('Morning', date: h.today, remindAt: 600);
    h.planner.complete(h.planner.add('Finished', date: h.today).id);
    await t.pumpAndSettle();
    final today = shown()['today'] as Map;
    expect(titles(today), [
      'Morning',
      'Evening',
      'Urgent',
      'Later',
      'Finished',
    ]);
    expect((today['done'], today['total']), (1, 5));
    expect(((today['tasks'] as List).first as Map)['meta'], '10:00');
    expect(shown()['day'], '28');
    expect(shown()['weekday'], 'Monday');
  });

  testWidgets('WGT-2 next up and lists', (t) async {
    await h.start(t);
    final list = h.planner.addList('Groceries');
    h.planner.add('Oat milk', listId: list.id);
    h.planner.add('Loose end');
    h.planner.add('Report', date: h.today, remindAt: 600);
    await t.pumpAndSettle();
    expect((shown()['next'] as Map)['title'], 'Report');
    final lists = shown()['lists'] as List;
    expect(lists.map((l) => (l as Map)['name']), ['Inbox', 'Groceries']);
    expect(titles(lists[0]), ['Loose end']);
    expect(titles(lists[1]), ['Oat milk']);
  });

  testWidgets('WGT-3 overdue and the week', (t) async {
    await h.start(t);
    h.planner.add('Old', date: DateTime(2026, 12, 24));
    h.planner.add('Older', date: DateTime(2026, 12, 1));
    h.planner.add('Soon', date: DateTime(2026, 12, 30));
    await t.pumpAndSettle();
    expect(shown()['overdue'], {'count': 2, 'oldest': 'Tue 1 Dec'});
    final week = shown()['week'] as List;
    expect(week.length, 7);
    expect(week.map((d) => (d as Map)['count']), [0, 0, 1, 0, 0, 0, 0]);
    expect(week.map((d) => (d as Map)['day']).first, '28');
  });

  testWidgets('WGT-4 a locked app gives counts only', (t) async {
    h.planner.add('Secret', date: h.today, remindAt: 600);
    h.planner.add('Hidden', date: DateTime(2026, 12, 1));
    h.planner.addList('Private');
    await h.deps.lock.setPin('1234');
    await h.start(t);
    expect(h.device.widgets, isNot(contains('Secret')));
    expect(h.device.widgets, isNot(contains('Hidden')));
    expect(h.device.widgets, isNot(contains('Private')));
    expect(shown()['locked'], isTrue);
    expect((shown()['today'] as Map)['total'], 1);
    expect((shown()['overdue'] as Map)['count'], 1);

    h.device.actions.add('done:id0:2026-12-28');
    await applyWidgetActions(h.deps);
    expect(h.planner.task('id0')!.done, isFalse);
  });

  test('WGT-5 ticks and moves from a widget change the data', () async {
    final a = h.planner.add('Tick me', date: h.today);
    final b = h.planner.add('Late', date: DateTime(2026, 12, 1));
    final tick = 'done:${a.id}:2026-12-28';
    h.device.actions.addAll([tick, 'catchup', 'done:gone:', 'junk']);
    await applyWidgetActions(h.deps);
    expect(h.planner.task(a.id)!.done, isTrue);
    expect(h.planner.task(b.id)!.date, h.today);
    expect(h.device.actions, isEmpty);
    h.device.actions.add('reopen:${a.id}:2026-12-28');
    await applyWidgetActions(h.deps);
    expect(h.planner.task(a.id)!.done, isFalse);
  });

  testWidgets('WGT-5 an open app applies them at once', (t) async {
    final task = h.planner.add('Tick me', date: h.today);
    await h.start(t);
    h.device.actions.add('done:${task.id}:2026-12-28');
    await h.device.widgetTapped!();
    await t.pumpAndSettle();
    expect(h.planner.task(task.id)!.done, isTrue);
  });

  test('WGT-5 a second tick does not finish the next repeat', () async {
    final t = h.planner.add(
      'Water',
      date: h.today,
      repeat: const Repeat(unit: RepeatUnit.day),
    );
    final tick = 'done:${t.id}:2026-12-28';
    h.device.actions.add(tick);
    await applyWidgetActions(h.deps);
    h.device.actions.add(tick);
    await applyWidgetActions(h.deps);
    expect(h.planner.task(t.id)!.date, DateTime(2026, 12, 29));
  });

  testWidgets('WGT-6 redrawn after midnight', (t) async {
    h.now = DateTime(2026, 12, 28, 23, 59);
    await h.start(t);
    h.now = DateTime(2026, 12, 29, 0, 1);
    await t.pump(const Duration(minutes: 2));
    await t.pumpAndSettle();
    expect(shown()['weekday'], 'Tuesday');
  });

  testWidgets('WGT-7 opens a task, or a new one for tomorrow', (t) async {
    final task = h.planner.add('Look at me', date: h.today);
    h.device.launch = 'task:${task.id}';
    await h.start(t);
    expect(key('title'), findsOneWidget);
    expect(text('Mark as done'), findsOneWidget);
    await back(t);
    h.device.launch = 'add:tomorrow';
    await awayAndBack(t, () {});
    expect(text('Add to tomorrow'), findsOneWidget);
  });

  test('STO-10 reading again picks up what another copy wrote', () {
    final other = Harness.over(h.db);
    other.planner.add('From the background');
    expect(h.planner.tasks(), isEmpty);
    h.store.reload();
    expect(h.planner.tasks().single.title, 'From the background');
  });
}
