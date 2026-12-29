import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/backup.dart';
import 'package:tiko/data/lock.dart';
import 'package:tiko/data/secret.dart';
import 'package:tiko/data/transfer.dart';
import 'package:tiko/domain/repeat.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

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

  test('DTA-9 attachments stop at 50 MB in total', () {
    final task = h.planner.add('Big');
    final nine = Uint8List(9 * 1024 * 1024);
    for (var i = 0; i < 5; i++) {
      h.planner.attach(task.id, 'f$i', nine);
    }
    expect(h.planner.roomFor(nine.length), isFalse);
    expect(() => h.planner.attach(task.id, 'f5', nine), throwsArgumentError);
  });

  test('DTA-10 a backup leaves out removed files', () async {
    final task = h.planner.add('Docs');
    final kept = h.planner.attach(task.id, 'a', utf8.encode('kept'));
    final gone = h.planner.attach(task.id, 'b', utf8.encode('gone'));
    h.planner.removeAttachment(gone);
    final back = await readBackup(
      await makeBackup(h.store, 'passphrase', rounds: 2),
      'passphrase',
    );
    expect(back.blobs.keys, [kept]);
  });

  test('DTA-10 a backup with a record without an id is refused', () async {
    final records = utf8.encode('{"task":[{"title":"no id"}]}');
    final salt = randomSalt();
    final file = [
      ...utf8.encode(
        'TIKO\n{"version":1,"rounds":2,"salt":"${base64Encode(salt)}"}\n',
      ),
      ...await seal([
        ...[0, 0, 0, records.length],
        ...records,
      ], await deriveKey('p', salt, 2)),
    ];
    await expectLater(
      readBackup(file, 'p'),
      throwsA(
        isA<BackupError>().having((e) => e.message, 'why', contains('damaged')),
      ),
    );
  });

  testWidgets('DTA-11 an unknown priority does not break a screen', (t) async {
    applyImport(
      h.planner,
      parseImport(
        '{"task":[{"id":"a","title":"Odd","priority":9,"date":"2026-12-28"}]}',
      ),
    );
    await h.start(t);
    await tapAndSettle(t, text('Odd'));
    expect(t.takeException(), isNull);
  });

  testWidgets('LCK-4 locking clears messages that name tasks', (t) async {
    h.planner.add('Private thing', date: h.today);
    await h.deps.lock.setPin('1234');
    h.store.setSetting('lock.after', '0');
    await h.start(t);
    for (final d in ['1', '2', '3', '4']) {
      await tapAndSettle(t, key('pad-$d'));
    }
    await tapAndSettle(t, key('pad-unlock'));
    await tapAndSettle(t, key('check-Private thing'));
    expect(has('Private thing'), findsWidgets);
    await awayAndBack(t, () {});
    expect(has('Private thing'), findsNothing);
  });

  test('LCK-5 the wait after wrong PINs survives a restart', () async {
    await h.deps.lock.setPin('1234');
    for (var i = 0; i < 5; i++) {
      expect(await h.deps.lock.attempt('0000'), PinResult.wrong);
    }
    final restarted = Harness.over(h.db)..now = h.now;
    expect(await restarted.deps.lock.attempt('1234'), PinResult.wait);
    restarted.now = h.now.add(const Duration(seconds: 31));
    expect(await restarted.deps.lock.attempt('1234'), PinResult.right);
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

  testWidgets('REM-6 a refused schedule is tried again', (t) async {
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

  testWidgets('LST-6 deleting a list can be undone', (t) async {
    h.planner.addList('Work');
    await h.start(t);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, text('Work'));
    await tapAndSettle(t, tip('Rename or delete list'));
    await tapAndSettle(t, text('Delete list'));
    await tapAndSettle(t, text('Delete'));
    await tapAndSettle(t, text('Undo'));
    expect(h.planner.lists().single.name, 'Work');
  });
}
