import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  testWidgets('REM-4 reminders and the widget follow the tasks', (t) async {
    final h = Harness();
    await h.start(t);
    final task = h.planner.add('Pay rent', date: h.today, remindAt: 1080);
    await t.pumpAndSettle();
    expect(h.device.scheduled.single.at, DateTime(2026, 12, 28, 18));
    expect(h.device.widgetLines, ['Pay rent']);
    h.store.setSetting('lock.pin', 'x|y');
    await t.pumpAndSettle();
    expect(h.device.widgetLines, isEmpty);
    expect(h.device.scheduled.single.title, 'Tiko reminder');
    h.planner.complete(task.id);
    await t.pumpAndSettle();
    expect(h.device.scheduled, isEmpty);
  });
}
