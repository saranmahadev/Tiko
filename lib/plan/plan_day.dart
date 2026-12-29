import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/theme.dart';
import '../domain/day.dart';
import '../domain/task.dart';
import '../ui/common.dart';
import '../ui/kit.dart';

/// Tick what today is for: overdue and undated tasks, in one go.
class PlanDay extends StatefulWidget {
  const PlanDay({super.key, required this.deps});

  final Deps deps;

  @override
  State<PlanDay> createState() => _PlanDayState();
}

class _PlanDayState extends State<PlanDay> {
  late final _overdue = widget.deps.planner.overdue();
  late final _undated = widget.deps.planner
      .tasks()
      .where(
        (t) =>
            t.parentId == null &&
            widget.deps.planner.available(t) &&
            t.when == null,
      )
      .toList();
  final _picked = <String>{};

  void _done() {
    final deps = widget.deps;
    final planner = deps.planner;
    if (_picked.isNotEmpty) {
      deps.store.change('Plan', () {
        for (final id in _picked) {
          planner.move(id, planner.day);
        }
      });
    }
    Navigator.pop(context);
    if (_picked.isNotEmpty) {
      undoBar(context, deps, 'Added ${_picked.length} to today');
    }
  }

  @override
  Widget build(BuildContext context) {
    final planner = widget.deps.planner;
    final today = planner.day;
    final count = planner.today().length + _picked.length;
    final text = Theme.of(context).textTheme;
    final tone = Tone.of(context);

    Widget pick(Task t) {
      final on = _picked.contains(t.id);
      void flip() =>
          setState(() => on ? _picked.remove(t.id) : _picked.add(t.id));
      return TCard(
        selected: on,
        padding: const EdgeInsets.fromLTRB(6, 8, 16, 8),
        onTap: flip,
        child: Row(
          children: [
            Tick(
              key: Key('pick-${t.title}'),
              done: on,
              square: true,
              label: 'Do today: ${t.title}',
              onChanged: (_) => flip(),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.title, style: text.titleMedium),
                  Text(
                    t.when == null
                        ? 'No date'
                        : 'Was ${shortDay(t.when!, today)}',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return TPage(
      title: 'Plan my day',
      sub: 'Tick what you will do today',
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TCard(
            hero: true,
            child: Text(
              '$count task${count == 1 ? '' : 's'} today',
              style: text.titleMedium!.copyWith(color: tone.onHero),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('plan-done'),
              onPressed: _done,
              icon: const Icon(Icons.check),
              label: const Text('Done planning'),
            ),
          ),
        ],
      ),
      children: [
        if (_overdue.isNotEmpty) ...[
          Heading('Overdue', trailing: '${_overdue.length}'),
          for (final t in _overdue) pick(t),
        ],
        if (_undated.isNotEmpty) ...[
          Heading('No date yet', trailing: '${_undated.length}'),
          for (final t in _undated.take(50)) pick(t),
        ],
        if (_overdue.isEmpty && _undated.isEmpty)
          const Blank('Nothing waiting. Your plan is up to date.'),
      ],
    );
  }
}
