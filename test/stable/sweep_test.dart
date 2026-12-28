import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/app/cues.dart';
import 'package:tiko/capture/add_sheet.dart';
import 'package:tiko/capture/bulk_add.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/data/transfer.dart';
import 'package:tiko/data/vault.dart';
import 'package:tiko/dates/fresh_start.dart';
import 'package:tiko/dates/upcoming_screen.dart';
import 'package:tiko/design/theme.dart';
import 'package:tiko/focus/focus_mode.dart';
import 'package:tiko/focus/focus_screen.dart';
import 'package:tiko/focus/habits.dart';
import 'package:tiko/focus/journal.dart';
import 'package:tiko/focus/routines.dart';
import 'package:tiko/insight/insight_screens.dart';
import 'package:tiko/organise/library_screens.dart';
import 'package:tiko/organise/palette.dart';
import 'package:tiko/organise/search_screen.dart';
import 'package:tiko/own/data_screen.dart';
import 'package:tiko/own/lock_settings.dart';
import 'package:tiko/plan/calendar.dart';
import 'package:tiko/plan/goals.dart';
import 'package:tiko/plan/monthly_review.dart';
import 'package:tiko/plan/morning_plan.dart';
import 'package:tiko/plan/rituals.dart';
import 'package:tiko/plan/suggested_day.dart';
import 'package:tiko/plan/unstick.dart';
import 'package:tiko/plan/views.dart';
import 'package:tiko/plan/what_now.dart';
import 'package:tiko/settings/settings_screen.dart';
import 'package:tiko/settings/welcome.dart';
import 'package:tiko/shell/app_shell.dart';
import 'package:tiko/shell/more_screen.dart';
import 'package:tiko/tasks/all_tasks.dart';
import 'package:tiko/tasks/inbox_screen.dart';
import 'package:tiko/tasks/lists_screen.dart';
import 'package:tiko/tasks/new_field.dart';
import 'package:tiko/tasks/project_screen.dart';
import 'package:tiko/tasks/reminder_editor.dart';
import 'package:tiko/tasks/repeat_editor.dart';
import 'package:tiko/tasks/task_form.dart';
import 'package:tiko/tasks/task_screen.dart';
import 'package:tiko/tasks/today_screen.dart';

import '../support/harness.dart';

const _long =
    'Ring the landlord about the boiler that has been making a very strange '
    'noise since Tuesday supercalifragilisticexpialidocious 🔥';

/// Data of every kind, with awkward lengths.
Harness seeded(String mode) {
  final h = Harness();
  final p = Planner(h.store);
  h.store.setSetting('mode', mode);
  h.store.setSetting('onboarded', 'yes');
  final project = p.addProject(
    'A project with a very long name indeed',
    fields: {'space': 'Work', 'outcome': _long},
  );
  p.updateProject(project.id, {
    'sections': ['Preparation and research'],
  });
  p.addProject('Home', fields: {'space': 'Home'});
  final a = p.add(_long, {
    'projectId': project.id,
    'planned': '2026-12-28',
    'deadline': '2026-12-30',
    'at': 600,
    'estimate': 600,
    'priority': 1,
    'tags': ['a-very-long-tag-name', 'two'],
    'notes': '# Head\n- [ ] $_long\nhttps://example.com/a/very/long/path',
    'ifThen': _long,
    'postponed': 4,
  });
  p.add(_long, {'parentId': a.id});
  p.add('Slipped $_long', {'planned': '2026-12-01'});
  p.add('Loose', {'planned': '2026-12-28', 'loose': 'week'});
  p.add('Inbox $_long');
  p.add('Waiting', {'status': 'waiting', 'waitingFor': _long});
  p.add('Someday $_long', {'someday': true});
  p.complete(p.add('Done $_long', {'estimate': 30, 'spent': 45}).id);
  p.delete(p.add('Binned $_long').id);
  p.addEvent(_long, p.day, 720, 30);
  p.addGoal(_long, _long, [project.id]);
  h.store.put('countdown', {'id': 'c', 'name': _long, 'date': '2027-03-01'});
  h.store.put('habit', {
    'id': 'hb',
    'name': _long,
    'measure': 'count',
    'target': 8,
    'perWeek': 7,
    'days': <String, int>{'2026-12-27': 8},
    'rest': <String>[],
  });
  h.store.put('journal', {'id': '2026-12-27', 'text': _long, 'mood': 4});
  p.saveView('A saved view with a long name', 'is:open');
  p.attach(a.id, '$_long.pdf', p.day.toString().codeUnits.toBytes());
  return h;
}

extension on List<int> {
  Uint8List toBytes() => Uint8List.fromList(this);
}

Map<String, Widget Function(Harness)> screens() {
  String first(Harness h) => h.store.all('task').first['id'] as String;
  String project(Harness h) => h.store.all('project').first['id'] as String;
  return {
    'shell': (h) => AppShell(deps: h.deps),
    'welcome': (h) => Welcome(deps: h.deps),
    'today': (h) => TodayScreen(deps: h.deps),
    'plan': (h) => UpcomingScreen(deps: h.deps),
    'lists': (h) => ListsScreen(deps: h.deps),
    'more': (h) => MoreScreen(deps: h.deps),
    'add': (h) => Scaffold(body: AddSheet(deps: h.deps)),
    'bulk': (h) => BulkAdd(deps: h.deps),
    'task': (h) => TaskScreen(deps: h.deps, id: first(h)),
    'form': (h) => TaskForm(deps: h.deps, id: first(h)),
    'reminders': (h) => ReminderEditor(initial: const []),
    'repeat': (h) => const RepeatEditor(),
    'field': (h) => NewField(deps: h.deps),
    'inbox': (h) => InboxScreen(deps: h.deps),
    'all': (h) => AllTasks(deps: h.deps),
    'project': (h) => ProjectScreen(deps: h.deps, id: project(h)),
    'search': (h) => SearchScreen(deps: h.deps, query: 'is:open'),
    'list': (h) => TaskList(
      deps: h.deps,
      title: 'Someday',
      load: () => h.deps.planner.tasks().toList(),
    ),
    'templates': (h) => Templates(deps: h.deps),
    'logbook': (h) => Logbook(deps: h.deps),
    'trash': (h) => Trash(deps: h.deps),
    'archived': (h) => Archived(deps: h.deps),
    'palette': (h) => Palette(deps: h.deps),
    'fresh': (h) => FreshStart(deps: h.deps),
    'morning': (h) => MorningPlan(deps: h.deps),
    'calendar': (h) => Calendar(deps: h.deps),
    'day': (h) => DayPlan(deps: h.deps, day: h.deps.planner.day),
    'board': (h) => Board(deps: h.deps),
    'matrix': (h) => Matrix(deps: h.deps),
    'timeline': (h) => Timeline(deps: h.deps),
    'table': (h) => TableView(deps: h.deps),
    'one': (h) => OneThing(deps: h.deps),
    'now': (h) => WhatNow(deps: h.deps),
    'unstick': (h) => Unstick(deps: h.deps, id: first(h)),
    'shutdown': (h) => Shutdown(deps: h.deps),
    'weekly': (h) => WeeklyReview(deps: h.deps),
    'goals': (h) => Goals(deps: h.deps),
    'suggest': (h) => SuggestedDay(deps: h.deps),
    'monthly': (h) => MonthlyReview(deps: h.deps),
    'focus': (h) => FocusScreen(deps: h.deps, taskId: first(h)),
    'focusmode': (h) =>
        FocusMode(deps: h.deps, title: _long, start: h.now, length: 25),
    'habits': (h) => Habits(deps: h.deps),
    'newhabit': (h) => NewHabit(deps: h.deps),
    'habit': (h) => HabitDetail(deps: h.deps, id: 'hb'),
    'routines': (h) => Routines(deps: h.deps),
    'newroutine': (h) => NewRoutine(deps: h.deps),
    'run': (h) =>
        RunRoutine(deps: h.deps, name: _long, steps: const [(_long, 5)]),
    'journal': (h) => Journal(deps: h.deps),
    'insights': (h) => Insights(deps: h.deps),
    'life': (h) => LifeTimeline(deps: h.deps),
    'year': (h) => YearReview(deps: h.deps),
    'data': (h) => DataScreen(deps: h.deps),
    'import': (h) => ImportPreview(
      deps: h.deps,
      drafts: const [Draft(title: _long, list: _long)],
    ),
    'snapshots': (h) =>
        SnapshotList(snapshots: Snapshots(h.store, MemoryVault(), 'k')),
    'lock': (h) => LockSettings(deps: h.deps),
    'settings': (h) => SettingsScreen(deps: h.deps),
  };
}

void main() {
  for (final (label, size, scale, mode, brightness) in [
    ('small, huge text', const Size(320, 568), 2.0, 'power', Brightness.light),
    (
      'small, large text',
      const Size(320, 568),
      1.6,
      'standard',
      Brightness.dark,
    ),
    ('landscape', const Size(844, 390), 1.3, 'power', Brightness.light),
    ('simple', const Size(390, 844), 1.0, 'simple', Brightness.dark),
  ]) {
    for (final MapEntry(key: name, value: build) in screens().entries) {
      testWidgets('STB-9 $name fits: $label', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final h = seeded(mode);
        await t.pumpWidget(
          MaterialApp(
            theme: tikoTheme(brightness),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: CueScope(cues: h.deps.cues, child: child!),
            ),
            home: build(h),
          ),
        );
        await t.pump(const Duration(milliseconds: 500));
        expect(t.takeException(), isNull);
        // Everything further down must lay out too.
        final down = find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        );
        for (var i = 0; i < 30 && down.evaluate().isNotEmpty; i++) {
          await t.drag(down.first, const Offset(0, -300), warnIfMissed: false);
          await t.pump(const Duration(milliseconds: 100));
          expect(t.takeException(), isNull);
        }
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
