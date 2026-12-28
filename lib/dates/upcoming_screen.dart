import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/day.dart';
import '../plan/plan_links.dart';
import '../ui/common.dart';

/// The Plan tab: ways to plan, then the next two weeks.
class UpcomingScreen extends StatelessWidget {
  const UpcomingScreen({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final today = planner.day;
    final open = planner.tasks().where((t) => !t.closed && !t.someday).toList();
    final loose = open.where((t) => t.loose != null).toList();
    return Screen(
      title: 'Plan',
      actions: [
        IconButton(
          tooltip: 'Add countdown',
          icon: const Icon(Icons.hourglass_empty),
          onPressed: () async {
            final name = await askText(context, 'Count down to');
            if (name == null || name.isEmpty || !context.mounted) return;
            final date = await pickDay(context, today);
            if (date != null) planner.addCountdown(name, date);
          },
        ),
      ],
      children: [
        ...planLinks(context, deps),
        for (var i = 0; i < 14; i++)
          if (addDays(today, i) case final d
              when open.any(
                (t) => t.loose == null && (t.planned == d || t.deadline == d),
              )) ...[
            Section(shortDay(d, today)),
            for (final t in open.where(
              (t) =>
                  t.loose == null &&
                  (t.planned == d || (t.deadline == d && t.planned == null)),
            ))
              TaskRow(deps, t),
            for (final t in open.where(
              (t) => t.deadline == d && t.planned != null && t.planned != d,
            ))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.flag_outlined,
                  semanticLabel: 'Deadline',
                ),
                title: Text('${t.title} is due'),
              ),
          ],
        if (loose.isNotEmpty) const Section('Some time'),
        for (final t in loose) TaskRow(deps, t),
        if (planner.countdowns().isNotEmpty) const Section('Countdowns'),
        for (final (name, days, id) in planner.countdowns())
          Panel(
            child: Row(
              children: [
                Expanded(
                  child: Text('$days day${days == 1 ? '' : 's'} to $name'),
                ),
                IconButton(
                  tooltip: 'Remove countdown $name',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    deps.store.remove('countdown', id);
                    undoBar(context, deps, 'Countdown removed');
                  },
                ),
              ],
            ),
          ),
      ],
    );
  });
}
