import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../ui/common.dart';
import '../ui/kit.dart';

/// Deleted tasks, kept for 30 days.
class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final trash = planner.trash();
    return TPage(
      title: 'Trash',
      sub: 'Kept for 30 days',
      footer: trash.isEmpty
          ? null
          : OutlinedButton(
              onPressed: () async {
                if (await confirm(
                  context,
                  'Delete for good?',
                  body: 'This cannot be undone.',
                  yes: 'Delete',
                )) {
                  planner.emptyTrash(all: true);
                }
              },
              child: const Text('Empty trash'),
            ),
      children: [
        if (trash.isEmpty) const Blank('Nothing here.'),
        if (trash.isNotEmpty)
          Group([
            for (final t in trash)
              Line(
                t.title,
                icon: Icons.delete_outline,
                value: 'Recover',
                trailing: const SizedBox(),
                onTap: () => planner.recover(t.id),
              ),
          ]),
      ],
    );
  });
}
