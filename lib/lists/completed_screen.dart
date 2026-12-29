import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/day.dart';
import '../tasks/task_card.dart';
import '../ui/common.dart';
import '../ui/kit.dart';

/// Finished tasks by day.
class CompletedScreen extends StatelessWidget {
  const CompletedScreen({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final log = planner.log();
    return TPage(
      title: 'Completed',
      sub: 'Tap the tick to bring a task back',
      children: [
        if (log.isEmpty) const Blank('Finished tasks appear here.'),
        for (final (day, tasks) in log.take(60)) ...[
          Heading(shortDay(day, planner.today), trailing: '${tasks.length}'),
          for (final t in tasks) TaskCard(deps, t),
        ],
      ],
    );
  });
}
