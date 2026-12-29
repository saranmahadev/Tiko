import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/app/cues.dart';
import 'package:tiko/backup/backup_screen.dart';
import 'package:tiko/capture/add_sheet.dart';
import 'package:tiko/data/transfer.dart';
import 'package:tiko/data/vault.dart';
import 'package:tiko/design/theme.dart';
import 'package:tiko/domain/repeat.dart';
import 'package:tiko/lists/completed_screen.dart';
import 'package:tiko/lists/list_screen.dart';
import 'package:tiko/lists/lists_screen.dart';
import 'package:tiko/lists/trash_screen.dart';
import 'package:tiko/lock/lock_settings.dart';
import 'package:tiko/plan/catch_up.dart';
import 'package:tiko/plan/plan_day.dart';
import 'package:tiko/plan/plan_screen.dart';
import 'package:tiko/search/search_screen.dart';
import 'package:tiko/settings/settings_screen.dart';
import 'package:tiko/settings/welcome.dart';
import 'package:tiko/shell/app_shell.dart';
import 'package:tiko/tasks/task_screen.dart';
import 'package:tiko/today/today_screen.dart';

import '../support/harness.dart';

const _long =
    'Ring the landlord about the boiler that has been making a very strange '
    'noise since Tuesday supercalifragilisticexpialidocious 🔥';

/// Data of every kind, with awkward lengths.
Harness seeded() {
  final h = Harness();
  final p = h.planner;
  h.store.setSetting('onboarded', 'yes');
  final list = p.addList('A list with a very long name indeed');
  p.addList('Home', icon: 'bag');
  final a = p.add(
    _long,
    listId: list.id,
    date: h.today,
    remindAt: 600,
    priority: 1,
    notes: '# Head\n- [ ] $_long\nhttps://example.com/a/very/long/path',
    repeat: const Repeat(unit: RepeatUnit.week, every: 2),
  );
  p.add(_long, parentId: a.id);
  p.add('Slipped $_long', date: DateTime(2026, 12, 1));
  p.add('Inbox $_long');
  p.add('Someday $_long', someday: true);
  p.add('Done $_long', done: true);
  p.delete(p.add('Binned $_long').id);
  p.attach(a.id, '$_long.pdf', Uint8List.fromList('bytes'.codeUnits));
  return h;
}

Map<String, Widget Function(Harness)> screens() {
  String task(Harness h) => h.store.all('task').first['id'] as String;
  String list(Harness h) => h.planner.lists().first.id;
  return {
    'shell': (h) => AppShell(deps: h.deps),
    'welcome': (h) => Welcome(deps: h.deps),
    'today': (h) => TodayScreen(deps: h.deps),
    'plan': (h) => PlanScreen(deps: h.deps),
    'planday': (h) => PlanDay(deps: h.deps),
    'catchup': (h) => CatchUp(deps: h.deps),
    'lists': (h) => ListsScreen(deps: h.deps),
    'list': (h) => ListScreen(deps: h.deps, id: list(h)),
    'inbox': (h) => ListScreen(deps: h.deps, kind: ListKind.inbox),
    'completed': (h) => CompletedScreen(deps: h.deps),
    'trash': (h) => TrashScreen(deps: h.deps),
    'add': (h) => Scaffold(body: AddSheet(deps: h.deps)),
    'task': (h) => TaskScreen(deps: h.deps, id: task(h)),
    'search': (h) => SearchScreen(deps: h.deps),
    'settings': (h) => SettingsScreen(deps: h.deps),
    'backup': (h) => BackupScreen(deps: h.deps),
    'lock': (h) => LockSettings(deps: h.deps),
    'import': (h) => ImportPreview(
      deps: h.deps,
      drafts: const [Draft(title: _long, list: _long)],
    ),
    'snapshots': (h) =>
        SnapshotList(snapshots: Snapshots(h.store, MemoryVault(), 'k')),
  };
}

void main() {
  for (final (label, size, scale, brightness) in [
    ('small, huge text', const Size(320, 568), 2.0, Brightness.light),
    ('small, large text', const Size(320, 568), 1.6, Brightness.dark),
    ('landscape', const Size(844, 390), 1.3, Brightness.light),
    ('phone', const Size(390, 844), 1.0, Brightness.dark),
  ]) {
    for (final MapEntry(key: name, value: build) in screens().entries) {
      testWidgets('UI-5 $name fits: $label', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final h = seeded();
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
