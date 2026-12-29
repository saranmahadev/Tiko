import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/backup.dart';
import 'package:tiko/data/lock.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/data/transfer.dart';

import '../support/harness.dart';

Finder key(String k) => find.byKey(Key(k));

void main() {
  late Harness h;
  late Planner p;
  setUp(() {
    h = Harness();
    p = Planner(h.store);
  });

  test('DTA-1 an encrypted backup restores everything', () async {
    p.add('Secret plan');
    h.store.setSetting('lock.pin', 'phone-only');
    final file = await makeBackup(h.store, 'horse staple', rounds: 2);
    expect(utf8.decode(file), isNot(contains('Secret plan')));

    final other = Harness().store;
    await expectLater(
      restoreBackup(other, file, 'wrong'),
      throwsA(isA<BackupError>()),
    );
    await restoreBackup(other, file, 'horse staple');
    expect(Planner(other).tasks().single.title, 'Secret plan');
    expect(other.setting('lock.pin'), isNull);
    await expectLater(
      restoreBackup(other, utf8.encode('junk'), 'x'),
      throwsA(isA<BackupError>()),
    );
  });

  test('DTA-2 exports in four formats', () {
    final home = p.addProject('Home');
    p.add('Paint, "blue"', {
      'projectId': home.id,
      'deadline': '2026-12-31',
      'notes': 'two\nlines',
    });
    final json = jsonDecode(exportAs(p, Format.json)) as Map;
    expect((json['task'] as List).single['title'], 'Paint, "blue"');
    expect(exportAs(p, Format.csv), contains('"Paint, ""blue"""'));
    expect(exportAs(p, Format.markdown), contains('## Home'));
    final ics = exportAs(p, Format.ics);
    expect(ics, contains('BEGIN:VTODO'));
    expect(ics, contains('DUE;VALUE=DATE:20261231'));
    expect(parseImport(exportAs(p, Format.csv)).single.title, 'Paint, "blue"');
  });

  test('DTA-3 imports the common formats and can be undone', () {
    final todoist = parseImport(
      'TYPE,CONTENT,DESCRIPTION,PRIORITY,INDENT,DATE\n'
      'task,Trip,,1,1,2027-01-05\n'
      'task,Tickets,,4,2,\n',
    );
    expect(todoist.map((d) => (d.title, d.priority, d.child)), [
      ('Trip', 1, false),
      ('Tickets', 4, true),
    ]);
    expect(todoist.first.date, DateTime(2027, 1, 5));

    final tick = parseImport(
      '"Date: 2026-12-28"\n'
      '"Version: 7.1"\n'
      '"List Name","Title","Content","Due Date","Priority","Status","Tags"\n'
      '"Work","Ship","notes","2027-01-02T00:00:00+0000","5","2","a, b"\n',
    ).single;
    expect(
      (tick.list, tick.title, tick.priority, tick.done),
      ('Work', 'Ship', 1, true),
    );
    expect(tick.tags, ['a', 'b']);

    final msTodo = parseImport(
      'Subject,Due Date,Notes,Priority,Status\n'
      'Renew,1/9/2027,keep,High,Not Started\n',
    ).single;
    expect((msTodo.date, msTodo.priority), (DateTime(2027, 1, 9), 1));

    expect(parseImport('Milk\nEggs\n').map((d) => d.title), ['Milk', 'Eggs']);

    final ics = parseImport(
      'BEGIN:VCALENDAR\r\nBEGIN:VTODO\r\nSUMMARY:Pay\\, now\r\n'
      'DUE:20270103T120000Z\r\nEND:VTODO\r\nEND:VCALENDAR\r\n',
    ).single;
    expect((ics.title, ics.date), ('Pay, now', DateTime(2027, 1, 3)));

    applyImport(p, [...todoist, tick]);
    expect(p.tasks(), hasLength(3));
    expect(p.projects().single.name, 'Work');
    h.store.undo();
    expect(p.tasks(), isEmpty);
    expect(p.projects(), isEmpty);
  });

  testWidgets('DTA-4 delete everything asks first', (t) async {
    p.add('Old');
    await h.start(t);
    await tapAndSettle(t, find.byTooltip('Settings'));
    await tapAndSettle(t, find.text('Backup and restore'));
    await tapAndSettle(t, find.text('Delete everything'));
    await t.enterText(key('ask'), 'DELETE');
    await tapAndSettle(t, find.text('OK'));
    expect(p.tasks(), isEmpty);
    expect(h.store.undoLabel, isNull);
  });

  testWidgets('DTA-5 a PIN locks the app and screenshots are blocked', (
    t,
  ) async {
    final lock = Lock(h.deps);
    await t.runAsync(() => lock.setPin('2468'));
    await lock.setSecure(true);
    expect(h.device.secure, isTrue);
    p.add('Hidden', {'planned': '2026-12-28'});
    await h.start(t);
    expect(find.text('Enter your PIN'), findsOneWidget);
    expect(find.text('Hidden'), findsNothing);
    expect(await t.runAsync(() => lock.check('0000')), isFalse);
    for (final d in '2468'.split('')) {
      await t.tap(key('pad-$d'));
    }
    await t.pump();
    await t.runAsync(() async {
      await t.tap(key('pad-unlock'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await t.pumpAndSettle();
    expect(find.text('Hidden'), findsOneWidget);

    // Back after more than a minute away, it locks again.
    void to(List<AppLifecycleState> states) =>
        states.forEach(t.binding.handleAppLifecycleStateChanged);
    to([
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    h.now = h.now.add(const Duration(minutes: 5));
    to([
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await t.pumpAndSettle();
    expect(find.text('Enter your PIN'), findsOneWidget);
  });
}
