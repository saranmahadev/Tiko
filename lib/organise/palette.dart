import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/task.dart';
import '../capture/add_sheet.dart';
import '../capture/bulk_add.dart';
import '../focus/focus_screen.dart';
import '../focus/habits.dart';
import '../focus/journal.dart';
import '../focus/routines.dart';
import '../insight/insight_screens.dart';
import '../own/data_screen.dart';
import '../plan/calendar.dart';
import '../plan/goals.dart';
import '../plan/monthly_review.dart';
import '../plan/morning_plan.dart';
import '../plan/suggested_day.dart';
import '../plan/rituals.dart';
import '../plan/views.dart';
import '../plan/what_now.dart';
import '../settings/settings_screen.dart';
import '../tasks/inbox_screen.dart';
import '../tasks/task_screen.dart';
import '../ui/common.dart';
import 'search_screen.dart';

/// Every action and task, by typing.
class Palette extends StatefulWidget {
  const Palette({super.key, required this.deps});

  final Deps deps;

  @override
  State<Palette> createState() => _PaletteState();
}

class _PaletteState extends State<Palette> {
  String _query = '';

  Deps get deps => widget.deps;

  List<(String, void Function(BuildContext))> _commands() {
    void Function(BuildContext) open(Widget screen) =>
        (c) => push(c, screen);
    final full = deps.mode != 'simple';
    return [
      ('Add a task', (c) => showAddSheet(c, deps)),
      ('Brain dump', open(BulkAdd(deps: deps))),
      ('Inbox', open(InboxScreen(deps: deps))),
      ('Search', open(SearchScreen(deps: deps))),
      if (full) ...[
        ('Plan my day', open(MorningPlan(deps: deps))),
        ('What now?', open(WhatNow(deps: deps))),
        ('Suggest a day', open(SuggestedDay(deps: deps))),
        ('Monthly review', open(MonthlyReview(deps: deps))),
        ('Calendar', open(Calendar(deps: deps))),
        ('Board', open(Board(deps: deps))),
        ('Shutdown', open(Shutdown(deps: deps))),
        ('Weekly review', open(WeeklyReview(deps: deps))),
        ('Goals', open(Goals(deps: deps))),
        ('Focus timer', open(FocusScreen(deps: deps))),
        ('Habits', open(Habits(deps: deps))),
        ('Routines', open(Routines(deps: deps))),
        ('Journal', open(Journal(deps: deps))),
        ('Insights', open(Insights(deps: deps))),
      ],
      ('Your data', open(DataScreen(deps: deps))),
      ('Settings', open(SettingsScreen(deps: deps))),
      ('Undo', (c) => deps.store.undo()),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final commands = _commands().where((c) => c.$1.toLowerCase().contains(q));
    final tasks = q.isEmpty
        ? <Task>[]
        : deps.planner.search(q).take(20).toList();
    return Screen(
      title: 'Jump to',
      children: [
        TextField(
          key: const Key('command'),
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Action or task'),
          onChanged: (v) => setState(() => _query = v),
        ),
        for (final t in tasks)
          Link(
            t.title,
            icon: Icons.check_circle_outline,
            onTap: () {
              Navigator.pop(context);
              push(context, TaskScreen(deps: deps, id: t.id));
            },
          ),
        for (final (name, run) in commands)
          Link(
            name,
            onTap: () {
              final nav = Navigator.of(context);
              nav.pop();
              run(nav.context);
            },
          ),
      ],
    );
  }
}
