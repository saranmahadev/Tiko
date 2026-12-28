import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/group.dart';
import '../ui/common.dart';

class AllTasks extends StatelessWidget {
  const AllTasks({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final store = deps.store;
    final by = store.setting('groupBy') ?? 'project';
    final sort = store.setting('sortBy') ?? 'mine';
    final open = deps.planner.tasks().where(
      (t) =>
          !t.closed &&
          !t.event &&
          t.parentId == null &&
          deps.planner.inSpace(t),
    );
    return Screen(
      title: 'All tasks',
      children: [
        const Section('Group by'),
        Choices<String>(
          options: groupings,
          value: by,
          onSelected: (v) => store.setSetting('groupBy', v!),
        ),
        const Section('Sort by'),
        Choices<String>(
          options: sortings,
          value: sort,
          onSelected: (v) => store.setSetting('sortBy', v!),
        ),
        for (final (heading, tasks) in grouped(
          open,
          by,
          sort,
          deps.planner,
        )) ...[
          Section(heading, trailing: '${tasks.length}'),
          for (final t in tasks) TaskRow(deps, t),
        ],
      ],
    );
  });
}
