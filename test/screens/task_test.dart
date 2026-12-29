import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/domain/repeat.dart';
import 'package:tiko/tasks/notes_view.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

  testWidgets('TSK-1 one screen reads and changes a task', (t) async {
    h.planner.addList('Work');
    final task = h.planner.add('Report', date: h.today);
    await h.start(t);
    await tapAndSettle(t, text('Report'));
    await t.enterText(key('title'), 'Send report');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await tapAndSettle(t, text('Remind me'));
    await tapAndSettle(t, text('Evening'));
    await tapAndSettle(t, text('Repeat'));
    await tapAndSettle(t, text('Every week'));
    await tapAndSettle(t, text('List'));
    await tapAndSettle(t, find.text('Work').last);
    await tapAndSettle(t, text('Priority'));
    await tapAndSettle(t, text('Medium'));
    await tapAndSettle(t, key('add-step'));
    await t.enterText(key('ask'), 'Collect numbers');
    await tapAndSettle(t, text('OK'));
    await tapAndSettle(t, key('check-Collect numbers'));
    expect(text('1 of 1'), findsOneWidget);
    await tapAndSettle(t, text('Add notes'));
    await t.enterText(key('notes'), 'Attach the chart');
    await tapAndSettle(t, text('Save'));
    h.device.attachment = ('chart.txt', Uint8List.fromList([1, 2]));
    await tapAndSettle(t, text('Attach a file'));
    expect(text('chart.txt'), findsOneWidget);
    var now = h.planner.task(task.id)!;
    expect(now.title, 'Send report');
    expect(now.remindAt, 18 * 60);
    expect(now.repeat!.unit, RepeatUnit.week);
    expect(h.planner.list(now.listId)!.name, 'Work');
    expect(now.priority, 2);
    expect(now.notes, 'Attach the chart');
    await tapAndSettle(t, key('mark-done'));
    now = h.planner.task(task.id)!;
    // It repeats, so it moves on instead of closing.
    expect(now.date, DateTime(2027, 1, 4));
  });

  testWidgets('TSK-1 leaving keeps a changed title, not an empty one', (
    t,
  ) async {
    final task = h.planner.add('Edit me', date: h.today);
    await h.start(t);
    await tapAndSettle(t, text('Edit me'));
    await t.enterText(key('title'), 'Edited');
    await back(t);
    expect(h.planner.task(task.id)!.title, 'Edited');
    await tapAndSettle(t, text('Edited'));
    await t.enterText(key('title'), '   ');
    await back(t);
    expect(h.planner.task(task.id)!.title, 'Edited');
  });

  testWidgets('TSK-3 finishing a repeat names the next date', (t) async {
    h.planner.add(
      'Rent',
      date: h.today,
      repeat: const Repeat(unit: RepeatUnit.month, anchorDay: 28),
    );
    await h.start(t);
    await tapAndSettle(t, key('check-Rent'));
    expect(has('Next: '), findsOneWidget);
    expect(has('28 Jan'), findsOneWidget);
  });

  testWidgets('TSK-6 a finished task can be reopened', (t) async {
    final task = h.planner.add('Done already', done: true);
    await h.start(t);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, text('Completed'));
    await tapAndSettle(t, key('check-Done already'));
    expect(h.planner.task(task.id)!.done, isFalse);
  });

  testWidgets('TSK-7 notes render and checklists tick', (t) async {
    const notes =
        '# Packing\n- [ ] pack\n- [x] book\n- bullet\n**bold** and *soft* '
        '`code` [site](https://example.org)';
    final task = h.planner.add('Trip', date: h.today, notes: notes);
    await h.start(t);
    await tapAndSettle(t, text('Trip'));
    expect(text('Packing'), findsOneWidget);
    expect(has('**'), findsNothing);
    await tapAndSettle(t, key('tick-pack'));
    expect(h.planner.task(task.id)!.notes, contains('- [x] pack'));
  });

  test('TSK-7 only web and mail links are followed', () {
    expect(toggleCheck('- [x] a\n- [ ] b', 1), '- [x] a\n- [x] b');
    expect(links('see [a](https://a.org) and http://b.org.'), [
      'https://a.org',
      'http://b.org',
    ]);
    expect(links('[x](javascript:alert)'), isEmpty);
  });

  testWidgets('TSK-9 one tap destroys nothing', (t) async {
    final task = h.planner.add('Keep me', date: h.today);
    await h.start(t);
    await tapAndSettle(t, text('Keep me'));
    await tapAndSettle(t, tip('Delete task'));
    expect(h.planner.trash().single.id, task.id);
    await tapAndSettle(t, text('Undo'));
    expect(h.planner.tasks(), hasLength(1));
  });

  testWidgets('STO-4 undo takes back only what it says', (t) async {
    h.planner.add('First', date: h.today);
    await h.start(t);
    await tapAndSettle(t, key('check-First'));
    final later = h.planner.add('Made after the message');
    await t.pump();
    await tapAndSettle(t, text('Undo'));
    expect(h.planner.task(later.id), isNotNull);
    expect(has('changed since'), findsOneWidget);
  });

  test('TSK-10 a late repeating task moves past today', () {
    final daily = h.planner.add(
      'Water',
      date: DateTime(2026, 12, 23),
      repeat: const Repeat(unit: RepeatUnit.day),
    );
    final monthly = h.planner.add(
      'Rent',
      date: DateTime(2026, 8, 31),
      repeat: const Repeat(unit: RepeatUnit.month),
    );
    h.planner.completeAll([daily.id, monthly.id]);
    expect(h.planner.task(daily.id)!.date, DateTime(2026, 12, 29));
    // The 31st is remembered through the short months passed over.
    expect(h.planner.task(monthly.id)!.date, DateTime(2026, 12, 31));
  });

  testWidgets('TSK-11 an overdue task can be given a picked date', (t) async {
    h.planner.add('Old', date: DateTime(2026, 12, 1));
    await h.start(t);
    await tapAndSettle(t, key('tab-Search'));
    await t.enterText(find.byType(TextField), 'Old');
    await t.pumpAndSettle();
    await tapAndSettle(t, text('Old').last);
    await tapAndSettle(t, text('When'));
    await tapAndSettle(t, text('Pick a date'));
    expect(t.takeException(), isNull);
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });

  testWidgets('TSK-12 typed notes are not thrown away', (t) async {
    final task = h.planner.add('Trip', date: h.today);
    await h.start(t);
    await tapAndSettle(t, text('Trip'));
    await tapAndSettle(t, text('Add notes'));
    await t.enterText(key('notes'), 'Passport');
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    expect(key('notes'), findsOneWidget);
    await back(t);
    expect(text('Discard what you typed?'), findsOneWidget);
    await tapAndSettle(t, text('Keep editing'));
    await tapAndSettle(t, text('Save'));
    expect(h.planner.task(task.id)!.notes, 'Passport');
  });

  testWidgets('REM-5 says when a reminder cannot ring', (t) async {
    h.device.accept = false;
    h.planner.add('Call', date: h.today);
    await h.start(t);
    await tapAndSettle(t, text('Call'));
    await tapAndSettle(t, text('Remind me'));
    await tapAndSettle(t, text('Evening'));
    expect(has('will not ring'), findsOneWidget);
    await back(t);
    await tapAndSettle(t, key('add'));
    await tapAndSettle(t, key('pill-remind'));
    await tapAndSettle(t, text('Evening'));
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: has('will not ring'),
      ),
      findsOneWidget,
    );
  });

  test('TSK-4 a damaged repeat still moves forward', () {
    final r = Repeat.fromDoc({'unit': 'day', 'every': 0});
    expect(r.next(DateTime(2026, 1, 1)), DateTime(2026, 1, 2));
  });
}
