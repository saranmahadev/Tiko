import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../ui/common.dart';

/// Ways out for a task that keeps moving.
class Unstick extends StatelessWidget {
  const Unstick({super.key, required this.deps, required this.id});

  final Deps deps;
  final String id;

  @override
  Widget build(BuildContext context) {
    final planner = deps.planner;
    final t = planner.task(id)!;
    void leave(String message) {
      Navigator.pop(context);
      undoBar(context, deps, message);
    }

    return Screen(
      title: 'Unstick',
      children: [
        Text(t.title, style: Theme.of(context).textTheme.titleLarge),
        Text('Moved ${t.postponed} times. What would make it easier?'),
        Link(
          'Make the first step tiny',
          onTap: () async {
            final step = await askText(context, 'First step, two minutes');
            if (step == null || step.isEmpty || !context.mounted) return;
            planner.add(step, {
              'parentId': id,
              'projectId': t.projectId,
              'estimate': 5,
            });
            planner.update(id, {'postponed': null});
            leave('Step added');
          },
        ),
        Link(
          'Decide when I will start',
          onTap: () async {
            final cue = await askText(context, 'When…', initial: t.ifThen);
            if (cue == null || cue.isEmpty || !context.mounted) return;
            planner.update(id, {'ifThen': cue, 'postponed': null});
            leave('Cue saved');
          },
        ),
        Link(
          'Not now: move to Someday',
          onTap: () {
            planner.update(id, {
              'someday': true,
              'planned': null,
              'postponed': null,
            }, 'Park');
            leave('Parked');
          },
        ),
        Link(
          'Let it go',
          onTap: () {
            planner.update(id, {'status': 'dropped'}, 'Drop');
            leave('Dropped');
          },
        ),
      ],
    );
  }
}
