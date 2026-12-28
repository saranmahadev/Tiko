import 'package:material_ui/material_ui.dart';

import '../domain/cue.dart';
import '../app/deps.dart';
import '../domain/task.dart';
import 'common.dart';

/// Task rows that can be dragged into the person's own order.
class TaskReorder extends StatelessWidget {
  const TaskReorder(this.deps, this.tasks, {super.key});

  final Deps deps;
  final List<Task> tasks;

  @override
  Widget build(BuildContext context) => ReorderableListView(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    onReorderStart: (_) => deps.cues.play(Cue.pick),
    onReorderEnd: (_) => deps.cues.play(Cue.drop),
    onReorderItem: (from, to) => deps.planner.reorder(tasks, from, to),
    children: [
      for (final t in tasks)
        Material(
          key: ValueKey(t.id),
          type: MaterialType.transparency,
          child: TaskRow(deps, t),
        ),
    ],
  );
}
