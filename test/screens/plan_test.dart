import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

  testWidgets('PLN-1 the week is one list, and a month', (t) async {
    h.planner.add('Today job', date: h.today);
    h.planner.add('Trains', date: DateTime(2026, 12, 29));
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    expect(text('Today job'), findsOneWidget);
    expect(text('Trains'), findsOneWidget);
    await tapAndSettle(t, key('day-2026-12-30'));
    expect(text('Today job'), findsNothing);
    await tapAndSettle(t, text('Add for Wed 30'));
    await t.enterText(key('title'), 'Midweek');
    await tapAndSettle(t, key('save'));
    expect(h.planner.on(DateTime(2026, 12, 30)).single.title, 'Midweek');

    await tapAndSettle(t, tip('Show month'));
    await tapAndSettle(t, tip('Next month'));
    await tapAndSettle(t, key('month-2027-01-04'));
    expect(text('Free'), findsOneWidget);
    await tapAndSettle(t, tip('Show week'));
  });

  testWidgets('PLN-2 Plan my day ticks tasks into today', (t) async {
    h.planner.add('Today job', date: h.today);
    h.planner.add('Loose end');
    h.planner.add('Missed', date: DateTime(2026, 12, 20));
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    await tapAndSettle(t, key('plan-day'));
    await tapAndSettle(t, key('plan-done'));
    // Nothing was chosen, so there is nothing to undo.
    expect(text('Undo'), findsNothing);
    await tapAndSettle(t, key('plan-day'));
    await tapAndSettle(t, key('pick-Missed'));
    await tapAndSettle(t, key('pick-Loose end'));
    expect(text('3 tasks today'), findsOneWidget);
    await tapAndSettle(t, key('plan-done'));
    expect(h.planner.dueToday(), hasLength(3));
    await tapAndSettle(t, text('Undo'));
    expect(h.planner.dueToday(), hasLength(1));
  });

  testWidgets('PLN-3 catch up one at a time or all at once', (t) async {
    h.planner.add('A', date: DateTime(2026, 12, 20));
    h.planner.add('B', date: DateTime(2026, 12, 21));
    h.planner.add('C', date: DateTime(2026, 12, 22));
    h.planner.add('D', date: DateTime(2026, 12, 27));
    await h.start(t);
    expect(text('4 overdue'), findsOneWidget);
    await tapAndSettle(t, key('catch-up'));
    await tapAndSettle(t, text('Someday'));
    await tapAndSettle(t, text('Delete'));
    expect(h.planner.someday().single.title, 'A');
    expect(h.planner.trash().single.title, 'B');
    await tapAndSettle(t, key('all-today'));
    expect(text('All caught up'), findsOneWidget);
    expect(h.planner.dueToday(), hasLength(2));
    expect(h.planner.overdue(), isEmpty);
  });
}
