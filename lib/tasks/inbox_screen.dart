import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/day.dart';
import '../ui/common.dart';

class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final items = planner.inbox();
    final first = items.firstOrNull;
    void triage(Map<String, dynamic> changes) =>
        planner.update(first!.id, changes, 'Sort');
    return Screen(
      title: 'Inbox',
      children: [
        if (first == null) const Empty('Inbox is clear.'),
        if (first != null) ...[
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  first.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    ActionChip(
                      label: const Text('Today'),
                      onPressed: () => triage({'planned': dayKey(planner.day)}),
                    ),
                    ActionChip(
                      label: const Text('Tomorrow'),
                      onPressed: () =>
                          triage({'planned': dayKey(addDays(planner.day, 1))}),
                    ),
                    ActionChip(
                      label: const Text('Someday'),
                      onPressed: () => triage({'someday': true}),
                    ),
                    for (final p in planner.projects())
                      ActionChip(
                        label: Text(p.name),
                        onPressed: () => triage({'projectId': p.id}),
                      ),
                    ActionChip(
                      label: const Text('Delete'),
                      onPressed: () {
                        planner.delete(first.id);
                        undoBar(context, deps, 'Moved to trash');
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          Section('Waiting in inbox', trailing: '${items.length}'),
          for (final t in items) TaskRow(deps, t),
        ],
      ],
    );
  });
}
