import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../organise/library_screens.dart';
import '../ui/common.dart';
import 'all_tasks.dart';
import 'inbox_screen.dart';
import 'project_screen.dart';

class ListsScreen extends StatelessWidget {
  const ListsScreen({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final projects = planner
        .projects()
        .where(
          (p) =>
              planner.space.isEmpty ||
              p.space.isEmpty ||
              p.space == planner.space,
        )
        .toList();
    final areas = {for (final p in projects) p.area};
    return Screen(
      title: 'Lists',
      actions: [
        IconButton(
          tooltip: 'New project',
          icon: const Icon(Icons.add),
          onPressed: () async {
            final name = await askText(context, 'Project name');
            if (name == null || name.isEmpty || !context.mounted) return;
            final area = await askText(
              context,
              'Area, such as Work or Home',
              initial: 'Personal',
            );
            if (area == null) return;
            planner.addProject(name, area: area.isEmpty ? 'Personal' : area);
          },
        ),
      ],
      children: [
        Link(
          'Inbox',
          icon: Icons.inbox_outlined,
          value: '${planner.inbox().length}',
          onTap: () => push(context, InboxScreen(deps: deps)),
        ),
        Link(
          'All tasks',
          icon: Icons.view_list_outlined,
          onTap: () => push(context, AllTasks(deps: deps)),
        ),
        for (final area in areas) ...[
          Section(area),
          for (final p in projects.where((p) => p.area == area))
            Link(
              p.name,
              icon: Icons.list,
              value:
                  '${planner.inProject(p.id).where((t) => !t.closed).length}',
              subtitle: p.sequential ? 'One step at a time' : null,
              onTap: () => push(context, ProjectScreen(deps: deps, id: p.id)),
            ),
        ],
        const Section('More lists'),
        ...libraryLinks(context, deps),
      ],
    );
  });
}
