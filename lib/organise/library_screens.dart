import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/store.dart';
import '../domain/day.dart';
import '../domain/task.dart';
import '../ui/common.dart';
import 'search_screen.dart';
import 'templates.dart';

/// The library entries on the Lists tab.
List<Widget> libraryLinks(BuildContext context, Deps deps) {
  final planner = deps.planner;
  Widget link(String label, IconData icon, Widget screen, [String? subtitle]) =>
      Link(
        label,
        key: Key(label.toLowerCase()),
        icon: icon,
        subtitle: subtitle,
        onTap: () => push(context, screen),
      );
  return [
    link('Search', Icons.search, SearchScreen(deps: deps)),
    for (final (name, query, id) in planner.views())
      Link(
        name,
        icon: Icons.filter_list,
        subtitle: query,
        onTap: () =>
            push(context, SearchScreen(deps: deps, query: query, viewId: id)),
      ),
    link(
      'Someday',
      Icons.lightbulb_outline,
      TaskList(deps: deps, title: 'Someday', load: planner.someday),
      planner.staleSomeday().isEmpty
          ? null
          : '${planner.staleSomeday().length} ideas to look at again',
    ),
    link(
      'Waiting for',
      Icons.hourglass_bottom,
      TaskList(deps: deps, title: 'Waiting for', load: planner.waiting),
    ),
    link('Templates', Icons.copy_all, Templates(deps: deps)),
    if (planner.archived().isNotEmpty)
      link(
        'Archived projects',
        Icons.inventory_2_outlined,
        Archived(deps: deps),
      ),
    link('Completed', Icons.done_all, Logbook(deps: deps)),
    link('Trash', Icons.delete_outline, Trash(deps: deps)),
  ];
}

class TaskList extends StatelessWidget {
  const TaskList({
    super.key,
    required this.deps,
    required this.title,
    required this.load,
  });

  final Deps deps;
  final String title;
  final List<Task> Function() load;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final tasks = load();
    return Screen(
      title: title,
      children: [
        if (tasks.isEmpty) const Empty('Nothing here.'),
        for (final t in tasks) TaskRow(deps, t, showDay: true),
      ],
    );
  });
}

class Templates extends StatelessWidget {
  const Templates({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final all = deps.store.all('template').toList();
    return Screen(
      title: 'Templates',
      children: [
        if (all.isEmpty)
          const Empty('Save a project as a template to reuse it.'),
        for (final Doc t in all)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t['name'] as String),
            subtitle: Text('${(t['tasks'] as List).length} tasks. Tap to use.'),
            trailing: IconButton(
              tooltip: 'Delete template',
              icon: const Icon(Icons.close),
              onPressed: () {
                deps.store.remove('template', t['id'] as String);
                undoBar(context, deps, 'Template deleted');
              },
            ),
            onTap: () {
              applyTemplate(deps.planner, t['id'] as String);
              undoBar(context, deps, 'Project created');
            },
          ),
      ],
    );
  });
}

class Logbook extends StatelessWidget {
  const Logbook({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final log = deps.planner.log();
    return Screen(
      title: 'Completed',
      children: [
        if (log.isEmpty) const Empty('Finished tasks show up here.'),
        for (final (day, tasks) in log.take(60)) ...[
          Section(shortDay(day, deps.planner.day), trailing: '${tasks.length}'),
          for (final t in tasks) TaskRow(deps, t),
        ],
      ],
    );
  });
}

class Trash extends StatelessWidget {
  const Trash({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final items = planner.trash();
    return Screen(
      title: 'Trash',
      children: [
        const Text('Deleted tasks are removed for good after 30 days.'),
        if (items.isEmpty) const Empty('Trash is empty.'),
        for (final t in items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t.title),
            trailing: TextButton(
              onPressed: () => planner.recover(t.id),
              child: const Text('Recover'),
            ),
          ),
        if (items.isNotEmpty)
          TextButton(
            onPressed: () {
              planner.emptyOldTrash(all: true);
              undoBar(context, deps, 'Trash emptied');
            },
            child: const Text('Empty now'),
          ),
      ],
    );
  });
}

class Archived extends StatelessWidget {
  const Archived({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final all = deps.planner.archived();
    return Screen(
      title: 'Archived projects',
      children: [
        if (all.isEmpty) const Empty('Nothing archived.'),
        for (final p in all)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(p.name),
            subtitle: Text(p.area),
            trailing: TextButton(
              onPressed: () =>
                  deps.planner.updateProject(p.id, {'archived': false}),
              child: const Text('Bring back'),
            ),
          ),
      ],
    );
  });
}
