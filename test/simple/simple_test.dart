import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/backup.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/design/logo.dart';
import 'package:tiko/design/theme.dart';
import 'package:tiko/settings/welcome.dart';

import '../support/harness.dart';

Finder key(String k) => find.byKey(Key(k));
Finder text(String t) => find.text(t);
Finder has(String t) => find.textContaining(t);
Finder tip(String t) => find.byTooltip(t);

Future<void> back(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await t.pumpAndSettle();
}

void main() {
  late Harness h;
  late Planner p;
  setUp(() {
    h = Harness();
    p = Planner(h.store);
  });

  Future<void> welcome(WidgetTester t, {required bool still}) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: tikoTheme(Brightness.light),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: child!,
        ),
        home: Welcome(deps: h.deps),
      ),
    );
    await t.pump();
  }

  testWidgets('SIM-1 welcome features move and fill the screen', (t) async {
    final handle = t.ensureSemantics();
    await welcome(t, still: false);
    final first = find.text(features.first.$2).first;
    final before = t.getTopLeft(first).dx;
    await t.pump(const Duration(seconds: 2));
    expect(t.getTopLeft(first).dx, lessThan(before));
    // Rows reach from the header to the button, with no hole between.
    final wall = t.getRect(key('marquee'));
    expect(wall.height, greaterThan(300));
    expect(t.getRect(key('samples')).top - wall.bottom, lessThan(24));
    for (final (_, name, _) in features) {
      expect(find.bySemanticsLabel(RegExp(name)), findsWidgets, reason: name);
    }
    await t.tap(key('start'));
    expect(h.store.setting('onboarded'), 'yes');
    await t.pumpWidget(const SizedBox());
    handle.dispose();
  });

  testWidgets('SIM-1 with motion reduced it is a still list', (t) async {
    await welcome(t, still: true);
    await t.pumpAndSettle();
    expect(key('marquee'), findsNothing);
    expect(text(features.first.$2), findsOneWidget);
  });

  test('SIM-2 the dark theme layers page, card and hero', () {
    final theme = tikoTheme(Brightness.dark);
    final tone = theme.extension<Tone>()!;
    final page = theme.colorScheme.surface.computeLuminance();
    final card = tone.card.computeLuminance();
    final hero = tone.hero.computeLuminance();
    expect(page, lessThan(card));
    expect(card, lessThan(hero));
    for (final bg in [tone.card, tone.hero, tone.nav]) {
      for (final fg in [tone.onHero, tone.heroMuted]) {
        final ratio =
            (fg.computeLuminance() + 0.05) / (bg.computeLuminance() + 0.05);
        expect(ratio, greaterThan(4.5));
      }
    }
  });

  testWidgets('SIM-3 the bar holds four places and add', (t) async {
    await h.start(t);
    for (final tab in ['Plan', 'Lists', 'Search', 'Today']) {
      await tapAndSettle(t, key('tab-$tab'));
      expect(key('screen-$tab'), findsOneWidget);
    }
    await tapAndSettle(t, key('add'));
    expect(text('New task'), findsOneWidget);
  });

  testWidgets('SIM-4 one sheet: type, then tap what matters', (t) async {
    final list = p.addProject('Health');
    await h.start(t);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, key('add'));
    expect(text('Form'), findsNothing);
    await t.enterText(key('title'), 'Call the dentist');
    await tapAndSettle(t, key('pill-when'));
    await tapAndSettle(t, text('Tomorrow'));
    await tapAndSettle(t, key('pill-remind'));
    await tapAndSettle(t, text('Late morning'));
    await tapAndSettle(t, key('pill-list'));
    await tapAndSettle(t, find.text('Health').last);
    await tapAndSettle(t, key('pill-priority'));
    await tapAndSettle(t, text('High'));
    expect(text('Add to tomorrow'), findsOneWidget);
    await tapAndSettle(t, key('save'));
    final task = p.tasks().single;
    expect(
      (task.planned, task.projectId, task.priority),
      (DateTime(2026, 12, 29), list.id, 1),
    );
    expect(h.device.scheduled.single.at, DateTime(2026, 12, 29, 10));
  });

  testWidgets('SIM-5 one screen reads and changes a task', (t) async {
    p.addProject('Work');
    final task = p.add('Report', {'planned': '2026-12-28'});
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
    var now = p.task(task.id)!;
    expect(now.title, 'Send report');
    expect(now.reminders.single['at'], 18 * 60);
    expect(now.repeat!.unit, 'week');
    expect(p.project(now.projectId)!.name, 'Work');
    expect(now.priority, 2);
    expect(now.notes, 'Attach the chart');
    await tapAndSettle(t, key('mark-done'));
    now = p.task(task.id)!;
    // It repeats, so it moves on instead of closing.
    expect(now.planned, DateTime(2027, 1, 4));
  });

  testWidgets('SIM-6 Today: progress, overdue and swipes', (t) async {
    p.add('Old', {'planned': '2026-12-20'});
    p.add('Finish me', {'planned': '2026-12-28'});
    p.add('Move me', {'planned': '2026-12-28'});
    await h.start(t);
    expect(text('0 of 2 done'), findsOneWidget);
    expect(text('1 overdue'), findsOneWidget);
    await t.drag(text('Finish me'), const Offset(800, 0));
    await t.pumpAndSettle();
    expect(text('1 of 2 done'), findsOneWidget);
    await t.drag(text('Move me'), const Offset(-800, 0));
    await t.pumpAndSettle();
    expect(
      p.tasks().firstWhere((x) => x.title == 'Move me').planned,
      DateTime(2026, 12, 29),
    );
    expect(text('All done for today'), findsOneWidget);
  });

  testWidgets('SIM-7 the week is one list; Plan my day picks', (t) async {
    p.add('Today job', {'planned': '2026-12-28'});
    p.add('Trains', {'planned': '2026-12-29'});
    p.add('Loose end');
    p.add('Missed', {'planned': '2026-12-20'});
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    expect(text('Today job'), findsOneWidget);
    expect(text('Trains'), findsOneWidget);
    await tapAndSettle(t, key('day-2026-12-30'));
    expect(text('Today job'), findsNothing);
    await tapAndSettle(t, text('Add for Wed 30'));
    await t.enterText(key('title'), 'Midweek');
    await tapAndSettle(t, key('save'));
    expect(p.on(DateTime(2026, 12, 30)).single.title, 'Midweek');

    await tapAndSettle(t, tip('Show month'));
    await tapAndSettle(t, tip('Next month'));
    await tapAndSettle(t, key('month-2027-01-04'));
    expect(text('Free'), findsOneWidget);
    await tapAndSettle(t, tip('Show week'));

    await tapAndSettle(t, key('plan-day'));
    await tapAndSettle(t, key('pick-Missed'));
    await tapAndSettle(t, key('pick-Loose end'));
    expect(text('3 tasks today'), findsOneWidget);
    await tapAndSettle(t, key('plan-done'));
    expect(p.today(), hasLength(3));
    await tapAndSettle(t, text('Undo'));
    expect(p.today(), hasLength(1));
  });

  testWidgets('SIM-8 catch up one at a time or all at once', (t) async {
    p.add('A', {'planned': '2026-12-20'});
    p.add('B', {'planned': '2026-12-21'});
    p.add('C', {'planned': '2026-12-22'});
    p.add('D', {'planned': '2026-12-23'});
    await h.start(t);
    await tapAndSettle(t, key('catch-up'));
    await tapAndSettle(t, text('Someday'));
    await tapAndSettle(t, text('Delete'));
    expect(p.someday().single.title, 'A');
    expect(p.trash().single.title, 'B');
    await tapAndSettle(t, key('all-today'));
    expect(text('All caught up'), findsOneWidget);
    expect(p.today(), hasLength(2));
  });

  testWidgets('SIM-9 lists are made, renamed and deleted', (t) async {
    await h.start(t);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, tip('New list'));
    await t.enterText(key('list-name'), 'Garden');
    await tapAndSettle(t, key('icon-flag'));
    await tapAndSettle(t, key('create-list'));
    expect(p.projects().single.doc['icon'], 'flag');
    await tapAndSettle(t, text('Garden'));
    await tapAndSettle(t, key('add-here'));
    await t.enterText(key('title'), 'Seeds');
    await tapAndSettle(t, key('save'));
    await tapAndSettle(t, tip('Rename or delete list'));
    await tapAndSettle(t, text('Rename'));
    await t.enterText(key('ask'), 'Yard');
    await tapAndSettle(t, text('OK'));
    expect(text('Yard'), findsOneWidget);
    await tapAndSettle(t, tip('Rename or delete list'));
    await tapAndSettle(t, text('Delete list'));
    await tapAndSettle(t, text('Delete'));
    expect(p.projects(), isEmpty);
    expect(p.inbox().single.title, 'Seeds');
    expect(text('List deleted'), findsOneWidget);
  });

  testWidgets('SIM-10 long press selects several', (t) async {
    for (final name in ['One', 'Two', 'Three']) {
      p.add(name);
    }
    await h.start(t);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, text('Inbox'));
    await t.longPress(text('One'));
    await t.pumpAndSettle();
    await tapAndSettle(t, text('Two'));
    expect(text('2 selected'), findsOneWidget);
    await tapAndSettle(t, key('bulk-Move'));
    await tapAndSettle(t, text('Tomorrow'));
    expect(p.on(DateTime(2026, 12, 29)), hasLength(2));
    await tapAndSettle(t, text('Undo'));
    expect(p.inbox(), hasLength(3));
    await t.longPress(text('Three'));
    await t.pumpAndSettle();
    await back(t);
    expect(text('Inbox'), findsWidgets);
    await t.longPress(text('Three'));
    await t.pumpAndSettle();
    await tapAndSettle(t, key('bulk-Done'));
    expect(p.tasks().where((x) => x.done).single.title, 'Three');
  });

  testWidgets('SIM-11 search by words and chips', (t) async {
    p.add('Send report', {'priority': 1, 'planned': '2026-12-28'});
    p.add('Expense report');
    p.complete(p.add('Old report').id);
    await h.start(t);
    await tapAndSettle(t, key('tab-Search'));
    await t.enterText(key('query'), 'report');
    await t.pumpAndSettle();
    expect(text('3 found'), findsOneWidget);
    await tapAndSettle(t, text('Open'));
    expect(text('2 found'), findsOneWidget);
    await tapAndSettle(t, text('High priority'));
    expect(text('1 found'), findsOneWidget);
    await tapAndSettle(t, text('High priority'));
    await tapAndSettle(t, text('Has a date'));
    expect(text('1 found'), findsOneWidget);
  });

  testWidgets('SIM-12 settings are few and plain', (t) async {
    await h.start(t);
    await tapAndSettle(t, tip('Settings'));
    for (final gone in ['How much to show', 'Free time per day', 'Swipe']) {
      expect(has(gone), findsNothing);
    }
    await tapAndSettle(t, key('quiet'));
    expect(h.store.setting('quiet'), '1320-420');
    await tapAndSettle(t, text('Backup and restore'));
    expect(text('No backup yet'), findsOneWidget);
  });

  testWidgets('SIM-13 removed features are gone, their data kept', (t) async {
    h.store.put('habit', {'id': 'h', 'name': 'Read'});
    h.store.put('journal', {'id': '2026-12-27', 'text': 'A day'});
    h.store.setSetting('space', 'Work');
    p.add('Seen', {'planned': '2026-12-28'});
    await h.start(t);
    expect(text('Seen'), findsOneWidget);
    for (final tab in ['Today', 'Plan', 'Lists', 'Search']) {
      await tapAndSettle(t, key('tab-$tab'));
      for (final gone in ['Focus', 'Habit', 'Journal', 'Insights', 'Board']) {
        expect(has(gone), findsNothing, reason: '$gone on $tab');
      }
    }
    final file = await t.runAsync(
      () => makeBackup(h.store, 'horse staple', rounds: 2),
    );
    final other = Harness().store;
    await t.runAsync(() => restoreBackup(other, file!, 'horse staple'));
    expect(other.all('habit'), hasLength(1));
    expect(other.all('journal'), hasLength(1));
  });

  testWidgets('SIM-15 the logo is on Welcome, the icon and launch', (t) async {
    await welcome(t, still: true);
    expect(find.byType(Logo), findsOneWidget);
    String res(String f) =>
        File('android/app/src/main/res/$f').readAsStringSync();
    expect(
      res('drawable/ic_launcher_foreground.xml'),
      contains('M208,262L244,298L328,196'),
    );
    expect(
      res('mipmap-anydpi-v26/ic_launcher.xml'),
      contains('ic_launcher_monochrome'),
    );
    for (final f in ['values-v31', 'values-night-v31']) {
      expect(res('$f/styles.xml'), contains('windowSplashScreenBackground'));
    }
  });
}
