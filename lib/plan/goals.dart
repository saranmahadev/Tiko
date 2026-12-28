import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../ui/common.dart';

class Goals extends StatelessWidget {
  const Goals({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final goals = deps.store.all('goal').toList();
    return Screen(
      title: 'Goals',
      footer: FilledButton(
        onPressed: () async {
          final name = await askText(context, 'Goal');
          if (name == null || name.isEmpty || !context.mounted) return;
          final why = await askText(context, 'Why it matters');
          planner.addGoal(name, why ?? '', const []);
        },
        child: const Text('New goal'),
      ),
      children: [
        if (goals.isEmpty)
          const Empty('A goal gathers the projects that serve it.'),
        for (final g in goals)
          () {
            final (done, total) = planner.goalProgress(g);
            final ids = (g['projectIds'] as List).cast<String>();
            return Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    g['name'] as String,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    g['why'] as String,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: total == 0 ? 0 : done / total,
                    minHeight: 6,
                  ),
                  Text('$done of $total tasks'),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final p in planner.projects())
                        FilterChip(
                          label: Text(p.name),
                          selected: ids.contains(p.id),
                          onSelected: (on) => deps.store.put('goal', {
                            ...g,
                            'projectIds': [
                              ...ids.where((x) => x != p.id),
                              if (on) p.id,
                            ],
                          }),
                        ),
                    ],
                  ),
                  TextButton(
                    onPressed: () {
                      deps.store.remove('goal', g['id'] as String);
                      undoBar(context, deps, 'Goal removed');
                    },
                    child: const Text('Remove goal'),
                  ),
                ],
              ),
            );
          }(),
      ],
    );
  });
}
