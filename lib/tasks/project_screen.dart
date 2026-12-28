import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../organise/templates.dart';
import '../ui/common.dart';

class ProjectScreen extends StatelessWidget {
  const ProjectScreen({super.key, required this.deps, required this.id});

  final Deps deps;
  final String id;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final p = planner.project(id)!;
    final tasks = planner.inProject(id);
    final done = tasks.where((t) => t.done).length;
    return Screen(
      title: p.name,
      actions: [
        IconButton(
          tooltip: 'Add task here',
          icon: const Icon(Icons.add),
          onPressed: () async {
            final title = await askText(context, 'New task in ${p.name}');
            if (title != null && title.isNotEmpty) {
              planner.add(title, {'projectId': id});
            }
          },
        ),
      ],
      children: [
        Panel(
          onTap: () async {
            final text = await askText(
              context,
              'Done looks like',
              initial: p.outcome,
            );
            if (text != null) planner.updateProject(id, {'outcome': text});
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.outcome.isEmpty ? 'What does done look like?' : p.outcome),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: tasks.isEmpty ? 0 : done / tasks.length,
                minHeight: 6,
              ),
              const SizedBox(height: 4),
              Text('$done of ${tasks.length} done'),
            ],
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('One step at a time'),
          value: p.sequential,
          onChanged: (v) => planner.updateProject(id, {'sequential': v}),
        ),
        for (final t in tasks) TaskRow(deps, t),
        if (tasks.isEmpty) const Empty('No tasks yet.'),
        Link(
          'Project notes',
          subtitle: p.notes.isEmpty ? null : p.notes,
          onTap: () async {
            final text = await askText(context, 'Notes', initial: p.notes);
            if (text != null) planner.updateProject(id, {'notes': text});
          },
        ),
        Link(
          'Save as template',
          onTap: () {
            saveTemplate(planner, p.id);
            say(context, 'Saved as template');
          },
        ),
        Link(
          'Archive project',
          onTap: () {
            planner.updateProject(id, {'archived': true});
            Navigator.pop(context);
          },
        ),
      ],
    );
  });
}
