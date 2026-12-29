import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/edit.dart';
import '../design/theme.dart';
import '../domain/day.dart';
import '../ui/common.dart';
import '../ui/kit.dart';

/// Overdue tasks, one decision at a time.
class CatchUp extends StatefulWidget {
  const CatchUp({super.key, required this.deps});

  final Deps deps;

  @override
  State<CatchUp> createState() => _CatchUpState();
}

class _CatchUpState extends State<CatchUp> {
  late final int _total = widget.deps.planner.overdue().length;

  Deps get deps => widget.deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final left = planner.overdue();
    final today = planner.today;
    if (left.isEmpty) {
      return TPage(
        title: 'All caught up',
        footer: FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back to Today'),
        ),
        children: const [Blank('Nothing is overdue.')],
      );
    }
    final t = left.first;
    final text = Theme.of(context).textTheme;
    final tone = Tone.of(context);
    final done = (_total - left.length).clamp(0, _total);

    return TPage(
      title: 'Catch up',
      sub: '${left.length} overdue',
      footer: OutlinedButton(
        key: const Key('all-today'),
        onPressed: () {
          deps.store.change(Edit.move, () {
            for (final t in left) {
              planner.move(t.id, today);
            }
          });
          undoBar(context, deps, 'Moved to today');
        },
        child: Text(
          left.length == 1
              ? 'Move to today'
              : 'Move all ${left.length} to today',
        ),
      ),
      children: [
        Bar(_total == 0 ? 0 : done / _total),
        const SizedBox(height: 12),
        TCard(
          hero: true,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.title,
                style: text.headlineMedium!.copyWith(color: tone.onHero),
              ),
              const SizedBox(height: 8),
              Text(
                'Was for ${shortDay(t.date!, today)}',
                style: text.bodyMedium!.copyWith(color: tone.heroMuted),
              ),
            ],
          ),
        ),
        Option(
          'Do it today',
          icon: Icons.wb_sunny_outlined,
          onTap: () => moveTask(context, deps, t, today),
        ),
        Option(
          'Tomorrow',
          icon: Icons.arrow_forward,
          onTap: () => moveTask(context, deps, t, addDays(today, 1)),
        ),
        Option(
          'Pick a date',
          icon: Icons.calendar_month_outlined,
          onTap: () async {
            final day = await pickDay(context, today, first: today);
            if (day != null && context.mounted) {
              moveTask(context, deps, t, day);
            }
          },
        ),
        Option(
          'Someday',
          icon: Icons.hourglass_empty,
          onTap: () => moveTask(context, deps, t, null),
        ),
        Option(
          'Delete',
          icon: Icons.delete_outline,
          onTap: () => deleteTask(context, deps, t),
        ),
        Option(
          'Already done',
          icon: Icons.check,
          onTap: () => finish(context, deps, t, true),
        ),
      ],
    );
  });
}
