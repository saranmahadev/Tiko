import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/capacity.dart';
import '../domain/day.dart';
import '../domain/suggest.dart';
import '../ui/common.dart';

/// Proposes times for the best open tasks. Nothing changes until accepted.
class SuggestedDay extends StatelessWidget {
  const SuggestedDay({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) {
    final planner = deps.planner;
    final now = planner.now;
    final from = ((now.hour * 60 + now.minute + 14) ~/ 15 * 15).clamp(
      9 * 60,
      18 * 60,
    );
    final busy = [
      for (final t in planner.tasks())
        if (!t.closed && t.planned == planner.day && t.at != null)
          (t.at!, t.estimate ?? defaultEstimate),
    ];
    final open = planner
        .open()
        .where(
          (t) =>
              t.at == null && (t.planned == null || t.planned == planner.day),
        )
        .toList();
    final best = suggest(open, planner.day, minutes: 24 * 60);
    final factor = planner.factors();
    final plan = fitDay(
      [
        for (final (t, _) in best)
          (t, ((t.estimate ?? defaultEstimate) * factor(t)).round()),
      ],
      busy,
      from: from,
    )..sort((a, b) => a.$2.compareTo(b.$2));
    return Screen(
      title: 'Suggested day',
      footer: FilledButton(
        onPressed: plan.isEmpty
            ? null
            : () {
                deps.store.change('Accept day', () {
                  for (final (t, at) in plan) {
                    planner.update(t.id, {
                      'planned': dayKey(planner.day),
                      'loose': null,
                      'at': at,
                    }, 'Plan');
                  }
                });
                Navigator.pop(context);
                undoBar(context, deps, 'Day filled');
              },
        child: const Text('Accept'),
      ),
      children: [
        const Text('Best first, around what already has a time.'),
        if (plan.isEmpty) const Empty('Nothing to fit in before 18:00.'),
        for (final (t, at) in plan)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Text(clockText(at)),
            title: Text(t.title),
          ),
      ],
    );
  }
}
