import 'package:flutter_test/flutter_test.dart';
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

  test('DAT-2 only a passed deadline is late', () {
    p.add('Planned before', {'planned': '2026-12-20'});
    p.add('Due before', {'deadline': '2026-12-21'});
    expect(p.overdue().map((t) => t.title), ['Planned before', 'Due before']);
    final late = p.tasks().where((t) => t.deadline?.isBefore(p.day) ?? false);
    expect(late.map((t) => t.title), ['Due before']);
  });

  test('DAT-4 repeat rules land on the right days', () {
    DateTime next(Repeat r, DateTime d) => r.next(d)!;
    final d = DateTime(2026, 12, 25); // Friday
    expect(
      next(const Repeat(unit: 'day', every: 3), d),
      DateTime(2026, 12, 28),
    );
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

  test('DAT-5 repeats from date or completion, pauses and ends', () {
    Task make(Repeat r) =>
        p.add('R', {'planned': '2026-12-21', 'repeat': r.toDoc()});
    final fixed = make(const Repeat(unit: 'week'));
    p.complete(fixed.id);
    expect(p.task(fixed.id)!.planned, DateTime(2026, 12, 28));
    expect(p.tasks().where((t) => t.done), hasLength(1));

    final after = make(const Repeat(unit: 'week', fromCompletion: true));
    p.complete(after.id);
    expect(p.task(after.id)!.planned, DateTime(2027, 1, 4));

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
}
