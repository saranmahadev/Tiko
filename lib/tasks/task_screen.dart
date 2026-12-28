import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/planner.dart';
import '../domain/day.dart';
import '../ui/common.dart';
import 'task_form.dart';

class TaskScreen extends StatelessWidget {
  const TaskScreen({super.key, required this.deps, required this.id});

  final Deps deps;
  final String id;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final t = planner.task(id);
    if (t == null || t.deletedAt != null) {
      return const Screen(
        title: 'Task',
        children: [Empty('This task was deleted.')],
      );
    }
    final kids = planner.subtasks(id);
    final (done, total) = planner.progress(id);
    final project = planner.project(t.projectId);
    final meta = taskMeta(t, planner.day, showDay: true);
    return Screen(
      title: project?.name ?? 'Inbox',
      actions: [
        IconButton(
          key: const Key('edit'),
          tooltip: 'Edit all fields',
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => push(context, TaskForm(deps: deps, id: id)),
        ),
        IconButton(
          tooltip: 'Delete task',
          icon: const Icon(Icons.delete_outline),
          onPressed: () {
            planner.delete(id);
            Navigator.pop(context);
            undoBar(context, deps, 'Moved to trash');
          },
        ),
      ],
      children: [
        TaskRow(deps, t, showDay: true),
        if (meta.isNotEmpty)
          Text(meta, style: Theme.of(context).textTheme.bodySmall),
        if (t.notes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SelectableText(t.notes),
          ),
        for (final MapEntry(:key, :value) in t.custom.entries)
          Text('$key: $value'),
        Section('Steps', trailing: total == 0 ? null : '$done of $total'),
        if (total > 0)
          LinearProgressIndicator(value: done / total, minHeight: 6),
        for (final k in kids) TaskRow(deps, k),
        TextButton.icon(
          onPressed: () async {
            final title = await askText(context, 'New step');
            if (title != null && title.isNotEmpty) {
              planner.add(title, {'parentId': id, 'projectId': t.projectId});
            }
          },
          icon: const Icon(Icons.add),
          label: const Text('Add step'),
        ),
        const Section('Snooze'),
        Wrap(
          spacing: 8,
          children: [
            for (final (label, choice) in const [
              ('Later today', Snooze.laterToday),
              ('Tonight', Snooze.tonight),
              ('Tomorrow morning', Snooze.tomorrow),
            ])
              ActionChip(
                label: Text(label),
                onPressed: () {
                  planner.snooze(id, choice);
                  undoBar(context, deps, 'Snoozed');
                },
              ),
          ],
        ),
        const Section('Plan'),
        Wrap(
          spacing: 8,
          children: [
            for (final (label, days) in const [
              ('Today', 0),
              ('Tomorrow', 1),
              ('Next week', 7),
            ])
              ActionChip(
                label: Text(label),
                onPressed: () {
                  planner.update(id, {
                    'planned': dayKey(addDays(planner.day, days)),
                    'loose': null,
                    'someday': null,
                  }, 'Plan');
                },
              ),
            ActionChip(
              label: const Text('Someday'),
              onPressed: () => planner.update(id, {
                'someday': true,
                'planned': null,
              }, 'Park'),
            ),
            if (t.repeat != null)
              ActionChip(
                label: const Text('Skip once'),
                onPressed: () => planner.skip(id),
              ),
          ],
        ),
      ],
    );
  });
}
