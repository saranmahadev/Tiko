import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  testWidgets('REM-4 reminders follow the tasks', (t) async {
    final h = Harness();
    await h.start(t);
    final task = h.planner.add('Pay rent', date: h.today, remindAt: 1080);
    await t.pumpAndSettle();
    expect(h.device.scheduled.single.at, DateTime(2026, 12, 28, 18));
    expect(h.device.widgets, contains('Pay rent'));
    h.store.setSetting('lock.pin', 'x|y');
    await t.pumpAndSettle();
    expect(h.device.widgets, isNot(contains('Pay rent')));
    expect(h.device.scheduled.single.title, 'Tiko reminder');
    h.planner.complete(task.id);
    await t.pumpAndSettle();
    expect(h.device.scheduled, isEmpty);
  });

  testWidgets('REM-6 a refused schedule is tried again', (t) async {
    final h = Harness();
    await h.start(t);
    h.device.refuse = true;
    h.planner.add('Rent', date: h.today, remindAt: 1080);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(h.device.scheduled, isEmpty);
    h.device.refuse = false;
    h.store.touch();
    h.planner.add('Other');
    await t.pumpAndSettle();
    expect(h.device.scheduled.single.title, 'Rent');
  });
}
