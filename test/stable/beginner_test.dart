import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/data/transfer.dart';
import 'package:tiko/data/vault.dart';
import 'package:tiko/domain/day.dart';

import '../support/harness.dart';

Finder key(String k) => find.byKey(Key(k));
Finder text(String t) => find.text(t);
Finder has(String t) => find.textContaining(t);

Future<void> back(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await t.pumpAndSettle();
}

Uint8List bytes(String s) => utf8.encode(s);

void main() {
  late Harness h;
  late Planner p;
  setUp(() {
    h = Harness();
    p = Planner(h.store);
  });

  Future<void> add(WidgetTester t, String title) async {
    await tapAndSettle(t, key('add'));
    await t.enterText(key('title'), title);
    await tapAndSettle(t, key('save'));
  }

  Future<void> yourData(WidgetTester t) async {
    await tapAndSettle(t, key('tab-More'));
    await tapAndSettle(t, key('data'));
  }

  testWidgets('STB-1 a task added from Today stays in sight', (t) async {
    await h.start(t);
    await add(t, 'Buy milk');
    expect(text('Buy milk'), findsOneWidget);
    expect(text('Added to Today'), findsOneWidget);
    await tapAndSettle(t, key('tab-Lists'));
    await add(t, 'Someday thing');
    expect(text('Added to Inbox'), findsOneWidget);
    expect(p.inbox().single.title, 'Someday thing');
  });

  testWidgets('STB-2 yesterday is still in sight', (t) async {
    p.add('Post letter', {'planned': '2026-12-27'});
    p.add('Water plants', {'planned': '2026-12-20'});
    await h.start(t);
    expect(text('From earlier'), findsOneWidget);
    expect(text('Post letter'), findsOneWidget);
    await tapAndSettle(t, key('all-today'));
    expect(p.today(evening: false), hasLength(2));
    expect(p.slipped(), isEmpty);
  });

  testWidgets('STB-3 restore asks and keeps a copy', (t) async {
    final vault = MemoryVault();
    final snapshots = Snapshots(h.store, vault, 'device key');
    h.useSnapshots(snapshots);
    p.add('Original');
    await h.start(t);
    await yourData(t);
    await tapAndSettle(t, text('Save encrypted backup'));
    await t.enterText(key('ask'), 'horse staple');
    await tapAndSettle(t, text('OK'));
    await t.enterText(key('ask'), 'horse staple');
    await tapAndSettle(t, text('OK'));
    p.add('Added later');
    h.device.picked = h.device.saved.values.last;
    Future<void> restore() async {
      await tapAndSettle(t, text('Restore from backup'));
      await t.enterText(key('ask'), 'horse staple');
      await tapAndSettle(t, text('OK'));
    }

    await restore();
    expect(has('Replace 2 tasks here with 1'), findsOneWidget);
    await tapAndSettle(t, text('Cancel'));
    expect(p.tasks(), hasLength(2));
    await restore();
    await tapAndSettle(t, text('Replace'));
    expect(p.tasks().map((x) => x.title), ['Original']);
    expect(await snapshots.list(), contains(Snapshots.beforeRestore));
    await snapshots.restore(Snapshots.beforeRestore);
    expect(p.tasks(), hasLength(2));
  });

  test('STB-4 import reads our exports and refuses the rest', () {
    final project = p.addProject('Home');
    p.add('=sum', {'projectId': project.id, 'planned': '2027-01-05'});
    p.add('Tax', {'deadline': '2027-01-31'});
    p.complete(p.add('Old').id);
    for (final format in [Format.json, Format.csv]) {
      final back = parseImport(exportAs(p, format));
      final first = back.firstWhere((d) => d.title == '=sum');
      expect(
        (first.planned, first.date, first.list),
        (DateTime(2027, 1, 5), null, 'Home'),
        reason: format.name,
      );
      expect(
        back.firstWhere((d) => d.title == 'Tax').date,
        DateTime(2027, 1, 31),
      );
      expect(back.firstWhere((d) => d.title == 'Old').done, isTrue);
    }
    final md = parseImport(exportAs(p, Format.markdown));
    expect(md.map((d) => d.title).toSet(), {'=sum', 'Tax', 'Old'});
    expect(md.firstWhere((d) => d.title == '=sum').list, 'Home');
    expect(md.firstWhere((d) => d.title == 'Old').done, isTrue);
    expect(parseImport('{"a": 1}'), isEmpty);
    expect(parseImport('PK\u0003\u0004\u0000\u0000stuff'), isEmpty);
  });

  testWidgets('STB-5 reminders while adding', (t) async {
    await h.start(t);
    await tapAndSettle(t, key('add'));
    await t.enterText(key('title'), 'Ring mum');
    await tapAndSettle(t, key('remind-At 18:00'));
    await tapAndSettle(t, key('save'));
    expect(h.device.scheduled.map((n) => n.at), [DateTime(2026, 12, 28, 18)]);
    await tapAndSettle(t, text('Ring mum'));
    await tapAndSettle(t, key('edit'));
    await tapAndSettle(t, text('Reminders'));
    await tapAndSettle(t, text('On the planned day, 09:00'));
    expect(has('will not ring'), findsOneWidget);
  });

  testWidgets('STB-6 typing is not thrown away', (t) async {
    await h.start(t);
    await tapAndSettle(t, key('add'));
    await t.enterText(key('title'), 'Half typed');
    await back(t);
    expect(text('Discard what you typed?'), findsOneWidget);
    await tapAndSettle(t, text('Keep editing'));
    expect(text('Half typed'), findsOneWidget);
    await tapAndSettle(t, find.byTooltip('Close'));
    await tapAndSettle(t, text('Discard'));
    expect(key('title'), findsNothing);
    await tapAndSettle(t, key('add'));
    await back(t);
    expect(key('title'), findsNothing);
    await tapAndSettle(t, key('add'));
    await tapAndSettle(t, find.byTooltip('Add many at once'));
    await t.enterText(key('dump'), 'one\ntwo');
    await back(t);
    await tapAndSettle(t, text('Discard'));
    final task = p.add('Edit me', {'planned': '2026-12-28'});
    await t.pumpAndSettle();
    await tapAndSettle(t, text('Edit me'));
    await tapAndSettle(t, key('edit'));
    await t.enterText(key('title'), 'Edited');
    await back(t);
    await tapAndSettle(t, text('Keep editing'));
    await tapAndSettle(t, key('save'));
    expect(p.task(task.id)!.title, 'Edited');
  });

  testWidgets('STB-7 no habits where they cannot be found', (t) async {
    h.store.setSetting('mode', 'simple');
    await h.start(t);
    await tapAndSettle(t, key('add'));
    await tapAndSettle(t, text('Form'));
    expect(text('Habit'), findsNothing);
    await tapAndSettle(t, find.byTooltip('Close'));
    h.store.setSetting('mode', 'standard');
    await t.pumpAndSettle();
    await tapAndSettle(t, key('add'));
    await tapAndSettle(t, text('Form'));
    await tapAndSettle(t, text('Habit'));
    await t.enterText(key('title'), 'Drink water');
    await tapAndSettle(t, key('save'));
    expect(text('Added to Habits'), findsOneWidget);
  });

  testWidgets('STB-8 the passphrase is typed twice', (t) async {
    p.add('A');
    await h.start(t);
    await yourData(t);
    await tapAndSettle(t, text('Save encrypted backup'));
    await t.enterText(key('ask'), 'horse staple');
    await tapAndSettle(t, text('OK'));
    await t.enterText(key('ask'), 'horse stable');
    await tapAndSettle(t, text('OK'));
    expect(has('did not match'), findsOneWidget);
    expect(h.device.saved, isEmpty);
  });

  testWidgets('STB-10 wrong input is answered', (t) async {
    p.add('Keep', {'planned': '2026-12-28'});
    await h.start(t);
    await tapAndSettle(t, key('add'));
    await tapAndSettle(t, key('save'));
    expect(text('Type what you need to do'), findsOneWidget);
    await tapAndSettle(t, find.byTooltip('Close'));
    await tapAndSettle(t, text('Keep'));
    await tapAndSettle(t, key('edit'));
    await t.enterText(key('title'), '  ');
    await tapAndSettle(t, key('save'));
    expect(text('A task needs a title.'), findsOneWidget);
    await back(t);
    await tapAndSettle(t, text('Discard'));
    await back(t);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, find.byTooltip('New project'));
    await t.enterText(key('ask'), 'Trip');
    await tapAndSettle(t, text('OK'));
    await tapAndSettle(t, text('Cancel'));
    expect(p.projects(), isEmpty);
    await yourData(t);
    await tapAndSettle(t, text('Delete everything'));
    await t.enterText(key('ask'), 'delet');
    await tapAndSettle(t, text('OK'));
    expect(text('Nothing was deleted.'), findsOneWidget);
    await tapAndSettle(t, text('Delete everything'));
    await t.enterText(key('ask'), 'delete');
    await tapAndSettle(t, text('OK'));
    expect(p.tasks(), isEmpty);
  });

  testWidgets('STB-11 one tap destroys nothing', (t) async {
    h.store.put('countdown', {
      'id': 'c',
      'name': 'Holiday',
      'date': '2027-03-01',
    });
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    await tapAndSettle(t, has('to Holiday'));
    expect(h.store.all('countdown'), hasLength(1));
    await tapAndSettle(t, find.byTooltip('Remove countdown Holiday'));
    expect(h.store.all('countdown'), isEmpty);
    await tapAndSettle(t, key('tab-More'));
    await tapAndSettle(t, key('lock'));
    await tapAndSettle(t, text('Lock with a PIN'));
    for (var i = 0; i < 2; i++) {
      await t.enterText(key('ask'), '1234');
      await tapAndSettle(t, text('OK'));
    }
    await tapAndSettle(t, text('Lock with a PIN'));
    await t.enterText(key('ask'), '9999');
    await tapAndSettle(t, text('OK'));
    expect(h.store.setting('lock.pin'), isNotEmpty);
    await tapAndSettle(t, text('Lock with a PIN'));
    await t.enterText(key('ask'), '1234');
    await tapAndSettle(t, text('OK'));
    expect(h.store.setting('lock.pin'), isEmpty);
  });

  testWidgets('STB-12 next date is named; no past dates', (t) async {
    p.add('Rent', {
      'planned': '2026-12-28',
      'repeat': {'unit': 'month', 'every': 1, 'anchorDay': 28},
    });
    await h.start(t);
    await tapAndSettle(t, key('check-Rent'));
    expect(has('Next: '), findsOneWidget);
    expect(has('28 Jan'), findsOneWidget);
    await tapAndSettle(t, key('add'));
    await tapAndSettle(t, key('slot-when'));
    await tapAndSettle(t, text('Pick date'));
    expect(
      t.widget<DatePickerDialog>(find.byType(DatePickerDialog)).firstDate,
      p.day,
    );
  });

  testWidgets('STB-13 undo takes back only what it says', (t) async {
    p.add('First', {'planned': '2026-12-28'});
    await h.start(t);
    await tapAndSettle(t, key('check-First'));
    final later = p.add('Made after the message');
    await t.pump();
    await tapAndSettle(t, text('Undo'));
    expect(p.task(later.id), isNotNull);
    expect(has('changed since'), findsOneWidget);
  });

  testWidgets('STB-14 plain words and a short Simple screen', (t) async {
    h.store.setSetting('mode', 'simple');
    p.add('Plain', {'planned': '2026-12-28'});
    await h.start(t);
    await tapAndSettle(t, text('Plain'));
    expect(key('focus'), findsNothing);
    expect(text('If-then cue'), findsNothing);
    expect(text('Attach a file'), findsNothing);
    await tapAndSettle(t, text('Plain'));
    await back(t);
    expect(text('Today'), findsWidgets);
    expect(key('edit'), findsNothing);
    await tapAndSettle(t, text('Plain'));
    await tapAndSettle(t, key('edit'));
    for (final label in ['Do on', 'Due by', 'Hide until']) {
      expect(text(label), findsOneWidget);
    }
  });

  testWidgets('STB-15 Today says what next', (t) async {
    await h.start(t);
    expect(has('Tap + to add'), findsOneWidget);
    p.add('In the inbox');
    await t.pumpAndSettle();
    await tapAndSettle(t, text('1 in your Inbox'));
    expect(text('In the inbox'), findsWidgets);
    await back(t);
    p.add('Only', {'planned': '2026-12-28'});
    await t.pumpAndSettle();
    await tapAndSettle(t, key('check-Only'));
    expect(text('All done for today.'), findsOneWidget);
  });

  testWidgets('STB-16 offers can be taken or dismissed', (t) async {
    for (var i = 0; i < 3; i++) {
      p.add('t$i', {'planned': '2026-12-28'});
    }
    await h.start(t);
    await tapAndSettle(t, key('offer-summary-yes'));
    expect(h.store.setting('digest'), 'yes');
    expect(key('offer-summary-yes'), findsNothing);
    for (var i = 3; i < 10; i++) {
      p.add('t$i');
    }
    await t.pumpAndSettle();
    await tapAndSettle(t, key('offer-backup-no'));
    expect(key('offer-backup-yes'), findsNothing);
    h.now = h.now.add(const Duration(days: 31));
    p.add('again');
    await t.pumpAndSettle();
    expect(key('offer-backup-yes'), findsOneWidget);
  });

  testWidgets('STB-17 the day turns when the app comes back', (t) async {
    p.add('Tomorrow job', {'planned': '2026-12-29'});
    await h.start(t);
    expect(text('Tomorrow job'), findsNothing);
    h.now = DateTime(2026, 12, 29, 7);
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pumpAndSettle();
    expect(text('Tomorrow job'), findsOneWidget);
    expect(dayKey(p.day), '2026-12-29');
  });

  testWidgets('STB-13 a step that changed nothing offers no undo', (t) async {
    p.add('Keep me', {'planned': '2026-12-28'});
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    await tapAndSettle(t, key('plan-morning'));
    await tapAndSettle(t, text('Start the day'));
    expect(text('Day planned'), findsOneWidget);
    expect(text('Undo'), findsNothing);
  });

  testWidgets('STB-6 looking at a task is not editing it', (t) async {
    p.add('Look', {'planned': '2026-12-28'});
    await h.start(t);
    await tapAndSettle(t, text('Look'));
    await tapAndSettle(t, key('edit'));
    await tapAndSettle(t, text('In the evening'));
    await tapAndSettle(t, text('In the evening'));
    await t.scrollUntilVisible(
      text('Reminders'),
      200,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tapAndSettle(t, text('Reminders'));
    await back(t);
    await back(t);
    expect(text('Discard what you typed?'), findsNothing);
    expect(key('edit'), findsOneWidget);
  });

  testWidgets('STB-6 journal and new habit ask before losing text', (t) async {
    await h.start(t);
    await tapAndSettle(t, key('tab-More'));
    await tapAndSettle(t, key('journal'));
    await t.enterText(key('entry'), 'A long day');
    await back(t);
    expect(text('Discard what you typed?'), findsOneWidget);
    await tapAndSettle(t, text('Discard'));
    await tapAndSettle(t, key('habits'));
    await tapAndSettle(t, text('New habit'));
    await tapAndSettle(t, find.text('Save habit'));
    expect(text('Give it a name first.'), findsOneWidget);
  });

  testWidgets('STB-5 the focus timer rings away from its screen', (t) async {
    p.add('Essay', {'planned': '2026-12-28'});
    await h.start(t);
    await tapAndSettle(t, text('Essay'));
    await tapAndSettle(t, key('focus'));
    await tapAndSettle(t, key('start'));
    expect(h.device.scheduled.single.at, DateTime(2026, 12, 28, 9, 55));
    await back(t);
    await back(t);
    expect(text('A focus timer is running'), findsOneWidget);
    await tapAndSettle(t, text('A focus timer is running'));
    await tapAndSettle(t, key('stop'));
    expect(h.device.scheduled, isEmpty);
  });

  test('STB-4 a JSON import keeps parked and leaves dropped', () {
    p.add('Parked', {'someday': true});
    p.add('Gone', {'status': 'dropped'});
    final back = parseImport(exportAs(p, Format.json));
    expect(back.map((d) => (d.title, d.someday)), [('Parked', true)]);
  });

  testWidgets('STB-16 samples do not trigger an offer', (t) async {
    await h.start(t, onboarded: false);
    await tapAndSettle(t, text('Get started'));
    await tapAndSettle(t, key('samples'));
    await tapAndSettle(t, text('Continue'));
    expect(key('offer-summary-yes'), findsNothing);
  });

  testWidgets('STB-9 the add button stays above the keyboard', (t) async {
    await h.start(t);
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpAndSettle();
    await tapAndSettle(t, key('add'));
    t.view.viewInsets = const FakeViewPadding(bottom: 250);
    await t.pumpAndSettle();
    expect(key('save').hitTestable(), findsOneWidget);
    expect(t.getBottomLeft(key('save')).dy, lessThanOrEqualTo(390));
  });
}
