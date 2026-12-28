import 'package:material_ui/material_ui.dart';

import '../focus/focus_screen.dart';
import '../own/data_screen.dart';
import '../app/deps.dart';
import '../dates/fresh_start.dart';
import '../domain/capacity.dart';
import '../domain/day.dart';
import '../organise/palette.dart';
import '../ui/reorderable.dart';
import '../plan/morning_plan.dart';
import '../ui/common.dart';
import 'inbox_screen.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, required this.deps});

  final Deps deps;

  /// One gentle offer at a time: a daily summary, then a backup.
  List<Widget> _offers(BuildContext context) {
    final store = deps.store;
    final count = deps.planner
        .tasks()
        .where((t) => t.doc['sample'] != true)
        .length;
    final now = store.clock().millisecondsSinceEpoch;
    const month = 30 * 24 * 60 * 60 * 1000;
    bool old(String key) =>
        now - (int.tryParse(store.setting(key) ?? '') ?? 0) > month;
    Widget offer(String id, String text, VoidCallback yes, VoidCallback no) =>
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text),
              Wrap(
                children: [
                  TextButton(
                    key: Key('offer-$id-yes'),
                    onPressed: yes,
                    child: const Text('Yes'),
                  ),
                  TextButton(
                    key: Key('offer-$id-no'),
                    onPressed: no,
                    child: const Text('Not now'),
                  ),
                ],
              ),
            ],
          ),
        );
    if (count >= 3 && store.setting('digest') == null) {
      return [
        offer(
          'summary',
          'Want a short reminder of your day, morning and evening?',
          () {
            store.setSetting('digest', 'yes');
            deps.device.requestNotifications();
          },
          () => store.setSetting('digest', 'no'),
        ),
      ];
    }
    if (count >= 10 && old('lastBackup') && old('backupAsked')) {
      return [
        offer(
          'backup',
          'Your tasks are only on this phone. Save a backup?',
          () => push(context, DataScreen(deps: deps)),
          () => store.setSetting('backupAsked', '$now'),
        ),
      ];
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final day = planner.day;
    final now = planner.today(evening: false);
    final evening = planner.today(evening: true);
    final done = planner.doneOn(day);
    final need = plannedMinutes([
      ...now,
      ...evening,
    ], factor: planner.factors());
    final free = planner.freeMinutes;
    final shown = {...now, ...evening}.map((t) => t.id).toSet();
    final earlier = [
      for (final t in planner.slipped())
        if (!shown.contains(t.id)) t,
    ];
    final inbox = planner.inbox().length;
    return Screen(
      title: 'Today',
      actions: [
        IconButton(
          key: const Key('palette'),
          tooltip: 'Jump to an action or task',
          icon: const Icon(Icons.search),
          onPressed: () => push(context, Palette(deps: deps)),
        ),
      ],
      children: [
        if (planner.spaces() case final spaces when spaces.isNotEmpty)
          Wrap(
            spacing: 8,
            children: [
              for (final space in ['', ...spaces])
                ChoiceChip(
                  key: Key('space-$space'),
                  label: Text(space.isEmpty ? 'Everything' : space),
                  selected: planner.space == space,
                  onSelected: (_) => deps.store.setSetting('space', space),
                ),
            ],
          ),
        Text(
          '${weekdayNames[day.weekday - 1]} ${day.day} ${monthNames[day.month - 1]}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (need > free)
          Panel(
            dark: true,
            onTap: () => push(context, MorningPlan(deps: deps)),
            child: Text(
              'Over by ${minutes(need - free)}: ${minutes(need)} planned, '
              '${minutes(free)} free',
            ),
          ),
        if ((deps.store.setting('focus') ?? '').isNotEmpty)
          Panel(
            onTap: () => push(
              context,
              FocusScreen(
                deps: deps,
                taskId: deps.store.setting('focus')!.split('|').first,
              ),
            ),
            child: const Text('A focus timer is running'),
          ),
        if (earlier.isNotEmpty) ...[
          Panel(
            key: const Key('fresh-start'),
            onTap: () => push(context, FreshStart(deps: deps)),
            child: Text(
              '${earlier.length} unfinished from before. Sort them out',
            ),
          ),
          const Section('From earlier'),
          for (final t in earlier.take(10)) TaskRow(deps, t, showDay: true),
          TextButton(
            key: const Key('all-today'),
            onPressed: () {
              deps.store.change('Fresh Start', () {
                for (final t in earlier) {
                  planner.update(t.id, {'planned': dayKey(day), 'loose': null});
                }
              });
              undoBar(context, deps, 'Moved to today');
            },
            child: const Text('Move all to today'),
          ),
        ],
        if (now.isEmpty && evening.isEmpty && earlier.isEmpty) ...[
          Empty(
            done.isNotEmpty
                ? 'All done for today.'
                : 'Nothing planned yet. Tap + to add a task.',
          ),
          if (inbox > 0)
            TextButton(
              onPressed: () => push(context, InboxScreen(deps: deps)),
              child: Text('$inbox in your Inbox'),
            ),
        ],
        if (now.isNotEmpty) Section('Now', trailing: '${now.length}'),
        TaskReorder(deps, now),
        if (evening.isNotEmpty)
          Section('This evening', trailing: '${evening.length}'),
        TaskReorder(deps, evening),
        if (done.isNotEmpty) Section('Done', trailing: '${done.length}'),
        for (final t in done) TaskRow(deps, t),
        ..._offers(context),
      ],
    );
  });
}
