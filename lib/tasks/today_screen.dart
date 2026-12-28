import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../dates/fresh_start.dart';
import '../domain/capacity.dart';
import '../domain/day.dart';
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
    ], factor: planner.estimateFactor);
    final free = planner.freeMinutes;
    return Screen(
      title: 'Today',
      children: [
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
        for (final t in now) TaskRow(deps, t),
        if (evening.isNotEmpty)
          Section('This evening', trailing: '${evening.length}'),
        for (final t in evening) TaskRow(deps, t),
        if (done.isNotEmpty) Section('Done', trailing: '${done.length}'),
        for (final t in done) TaskRow(deps, t),
      ],
    );
  });
}
