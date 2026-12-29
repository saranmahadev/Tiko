import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/domain/repeat.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

  Future<void> open(WidgetTester t, String row) async {
    await h.start(t);
    await tapAndSettle(t, text('Water plants'));
    await tapAndSettle(t, text(row));
  }

  testWidgets('TSK-4 a custom repeat can be built', (t) async {
    final task = h.planner.add('Water plants', date: h.today);
    await open(t, 'Repeat');
    await tapAndSettle(t, text('Custom'));
    await tapAndSettle(t, tip('More'));
    await tapAndSettle(t, tip('More'));
    await tapAndSettle(t, tip('Fewer'));
    await tapAndSettle(t, text('weeks'));
    await tapAndSettle(t, text('OK'));
    final repeat = h.planner.task(task.id)!.repeat!;
    expect((repeat.unit, repeat.every), (RepeatUnit.week, 3));
    expect(text('Every 3 weeks'), findsOneWidget);
    // Opening it again shows what is set; Never clears it.
    await tapAndSettle(t, text('Repeat'));
    await tapAndSettle(t, text('Never'));
    expect(h.planner.task(task.id)!.repeat, isNull);
  });

  testWidgets('REM-1 another time can be typed, but not one gone by', (
    t,
  ) async {
    final task = h.planner.add('Water plants', date: h.today);
    await open(t, 'Remind me');
    await tapAndSettle(t, text('Another time'));
    await tapAndSettle(t, text('OK'));
    expect(h.planner.task(task.id)!.remindAt, 12 * 60);
    h.now = DateTime(2026, 12, 28, 13);
    await tapAndSettle(t, text('Remind me'));
    await tapAndSettle(t, text('Another time'));
    await tapAndSettle(t, text('OK'));
    expect(has('would not ring'), findsOneWidget);
    expect(h.planner.task(task.id)!.remindAt, 12 * 60);
  });

  testWidgets('TSK-1 every choice of when moves the task', (t) async {
    final task = h.planner.add('Water plants', date: h.today);
    await open(t, 'When');
    for (final (choice, day) in [
      ('Tomorrow', DateTime(2026, 12, 29)),
      ('This weekend', DateTime(2027, 1, 2)),
      ('Next week', DateTime(2027, 1, 4)),
    ]) {
      if (find.byType(BottomSheet).evaluate().isEmpty) {
        await tapAndSettle(t, text('When'));
      }
      await tapAndSettle(
        t,
        find.descendant(of: find.byType(BottomSheet), matching: text(choice)),
      );
      expect(h.planner.task(task.id)!.date, day, reason: choice);
    }
    await tapAndSettle(t, text('When'));
    await tapAndSettle(t, text('Someday'));
    expect(h.planner.task(task.id)!.someday, isTrue);
  });
}
