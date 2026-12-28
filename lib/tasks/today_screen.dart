import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../dates/fresh_start.dart';
import '../domain/capacity.dart';
import '../domain/day.dart';
import '../organise/palette.dart';
import '../ui/reorderable.dart';
import '../plan/morning_plan.dart';
import '../ui/common.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, required this.deps});

  final Deps deps;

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
    ], factor: planner.factorFor);
    final free = planner.freeMinutes;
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
        if (planner.slipped() case final slipped when slipped.isNotEmpty)
          Panel(
            key: const Key('fresh-start'),
            onTap: () => push(context, FreshStart(deps: deps)),
            child: Text(
              '${slipped.length} task${slipped.length == 1 ? '' : 's'} slipped. '
              'Start fresh',
            ),
          ),
        if (now.isEmpty && evening.isEmpty)
          const Empty(
            'Nothing planned yet. Pick from your inbox, or enjoy the space.',
          ),
        if (now.isNotEmpty) Section('Now', trailing: '${now.length}'),
        TaskReorder(deps, now),
        if (evening.isNotEmpty)
          Section('This evening', trailing: '${evening.length}'),
        TaskReorder(deps, evening),
        if (done.isNotEmpty) Section('Done', trailing: '${done.length}'),
        for (final t in done) TaskRow(deps, t),
      ],
    );
  });
}
