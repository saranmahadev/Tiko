import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/domain/reminders.dart';
import 'package:tiko/domain/repeat.dart';
import 'package:tiko/domain/task.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  late Planner p;
  setUp(() {
    h = Harness();
    p = Planner(h.store);
  });

  test('DAT-1 a future start date hides the task', () {
    p.add('Soon', {'planned': '2026-12-28', 'start': '2026-12-30'});
    expect(p.today(evening: false), isEmpty);
    h.now = DateTime(2026, 12, 30, 9);
    expect(p.available(p.tasks().single), isTrue);
  });

  test('DAT-2 only a passed deadline is late', () {
    p.add('Planned before', {'planned': '2026-12-20'});
    p.add('Due before', {'deadline': '2026-12-20'});
    expect(p.late().map((t) => t.title), ['Due before']);
    expect(p.slipped().map((t) => t.title), ['Planned before']);
  });

  test('DAT-3 loose dates slip only when the week or month is over', () {
    p.add('Week', {'planned': '2026-12-28', 'loose': 'week'});
    p.add('Month', {'planned': '2026-12-01', 'loose': 'month'});
    h.now = DateTime(2027, 1, 3, 9);
    expect(p.slipped().map((t) => t.title), ['Month']);
    h.now = DateTime(2027, 1, 4, 9);
    expect(p.slipped(), hasLength(2));
  });

  test('DAT-4 repeat rules land on the right days', () {
    DateTime next(Repeat r, DateTime d) => r.next(d)!;
    final d = DateTime(2026, 12, 25); // Friday
    expect(next(const Repeat(unit: 'day', every: 3), d), DateTime(2026, 12, 28));
    expect(next(const Repeat(unit: 'week'), d), DateTime(2027, 1, 1));
    expect(
      next(const Repeat(unit: 'week', weekdays: [1, 5]), d),
      DateTime(2026, 12, 28),
    );
    expect(
      next(const Repeat(unit: 'month', monthRule: 'lastWeekday'), d),
      DateTime(2027, 1, 29),
    );
    expect(
      next(const Repeat(unit: 'month', monthRule: 'lastDay'), d),
      DateTime(2027, 1, 31),
    );
    const end = Repeat(unit: 'month', anchorDay: 31);
    expect(next(end, DateTime(2027, 1, 31)), DateTime(2027, 2, 28));
    expect(next(end, DateTime(2027, 2, 28)), DateTime(2027, 3, 31));
    expect(next(const Repeat(unit: 'year'), d), DateTime(2027, 12, 25));
  });

  test('DAT-5 repeats from date or completion, skips, pauses and ends', () {
    Task make(Repeat r) =>
        p.add('R', {'planned': '2026-12-21', 'repeat': r.toDoc()});
    final fixed = make(const Repeat(unit: 'week'));
    p.complete(fixed.id);
    expect(p.task(fixed.id)!.planned, DateTime(2027, 1, 4).subtract(const Duration(days: 7)));
    expect(p.tasks().where((t) => t.done), hasLength(1));

    final after = make(const Repeat(unit: 'week', fromCompletion: true));
    p.complete(after.id);
    expect(p.task(after.id)!.planned, DateTime(2027, 1, 4));
    p.skip(after.id);
    expect(p.task(after.id)!.planned, DateTime(2027, 1, 11));

    expect(const Repeat(unit: 'day', paused: true).next(p.day), isNull);
    final last = make(const Repeat(unit: 'day', left: 1));
    p.complete(last.id);
    expect(p.task(last.id)!.done, isFalse);
    p.complete(last.id);
    expect(p.task(last.id)!.done, isTrue);
  });

  test('DAT-6 reminders are absolute or before a date', () {
    p.add('Pay', {
      'planned': '2026-12-29',
      'deadline': '2026-12-31',
      'reminders': [
        {'from': 'planned', 'days': 0, 'at': 540},
        {'from': 'deadline', 'days': 1, 'at': 1080},
        {'on': '2027-01-02', 'at': 600},
      ],
    });
    expect(notices(p.tasks(), p.now).map((n) => n.at), [
      DateTime(2026, 12, 29, 9),
      DateTime(2026, 12, 30, 18),
      DateTime(2027, 1, 2, 10),
    ]);
  });

  test('DAT-7 snooze moves the task and rings then', () {
    final t = p.add('Call');
    p.snooze(t.id, Snooze.laterToday);
    expect(notices(p.tasks(), p.now).single.at, DateTime(2026, 12, 28, 12, 30));
    p.snooze(t.id, Snooze.tonight);
    expect(p.task(t.id)!.evening, isTrue);
    p.snooze(t.id, Snooze.nextWeek);
    expect(p.task(t.id)!.planned, DateTime(2027, 1, 4));
    expect(p.task(t.id)!.reminders, hasLength(1));
  });

  test('DAT-8 quiet hours delay all but persistent reminders', () {
    final t = p.add('Late', {'planned': '2026-12-28'});
    const quiet = (from: 1320, to: 420);
    final r = {'from': 'planned', 'days': 0, 'at': 1380};
    expect(reminderTime(t, r, quiet), DateTime(2026, 12, 29, 7));
    expect(
      reminderTime(t, {...r, 'persistent': true}, quiet),
      DateTime(2026, 12, 28, 23),
    );
  });

  testWidgets('DAT-9 Fresh Start re-plans slipped tasks', (tester) async {
    p.add('Car', {'planned': '2026-12-22'});
    p.add('Cables', {'planned': '2026-12-22'});
    await h.start(tester);
    await tapAndSettle(tester, find.byKey(const Key('fresh-start')));
    await tapAndSettle(tester, find.byKey(const Key('Car-Today')));
    await tapAndSettle(tester, find.byKey(const Key('Cables-Someday')));
    await tapAndSettle(tester, find.text('Apply choices'));
    expect(p.slipped(), isEmpty);
    expect(p.tasks().map((t) => (t.title, t.planned, t.someday)), [
      ('Car', DateTime(2026, 12, 28), false),
      ('Cables', null, true),
    ]);
    h.store.undo();
    expect(p.slipped(), hasLength(2));
  });

  testWidgets('DAT-10 upcoming shows days and countdowns', (tester) async {
    p.add('Dentist', {'planned': '2026-12-30'});
    p.addCountdown('Passport', DateTime(2027, 1, 14));
    await h.start(tester);
    await tapAndSettle(tester, find.byKey(const Key('tab-Plan')));
    expect(find.text('Dentist'), findsOneWidget);
    expect(find.text('17 days to Passport'), findsOneWidget);
  });
}
