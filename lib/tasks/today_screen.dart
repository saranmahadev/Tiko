import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../dates/fresh_start.dart';
import '../domain/day.dart';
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
    return Screen(
      title: 'Today',
      children: [
        Text(
          '${weekdayNames[day.weekday - 1]} ${day.day} ${monthNames[day.month - 1]}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (planner.slipped() case final slipped when slipped.isNotEmpty)
          Panel(
            key: const Key('fresh-start'),
            onTap: () => push(context, FreshStart(deps: deps)),
            child: Text('${slipped.length} tasks slipped. Start fresh'),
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
