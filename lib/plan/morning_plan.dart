import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/capacity.dart';
import '../domain/day.dart';
import '../ui/common.dart';

/// Pick today's tasks while watching the capacity fill.
class MorningPlan extends StatefulWidget {
  const MorningPlan({super.key, required this.deps});

  final Deps deps;

  @override
  State<MorningPlan> createState() => _MorningPlanState();
}

class _MorningPlanState extends State<MorningPlan> {
  late final _planner = widget.deps.planner;
  late final _candidates = _planner.open()
    ..sort((a, b) {
      int rank(t) => t.deadline == null
          ? 1000 + (t.priority == 0 ? 5 : t.priority as int)
          : daysBetween(_planner.day, t.deadline as DateTime);
      return rank(a).compareTo(rank(b));
    });
  late final _picked = <String>{
    for (final t in _candidates)
      if (t.planned == _planner.day) t.id,
  };

  @override
  Widget build(BuildContext context) {
    final need = plannedMinutes([
      ..._candidates.where((t) => _picked.contains(t.id)),
      // Appointments take their time whatever else is picked.
      ..._planner.tasks().where((t) => t.event && t.planned == _planner.day),
    ], factor: _planner.estimateFactor);
    final free = _planner.freeMinutes;
    return Screen(
      title: 'Plan my day',
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${minutes(need)} of ${minutes(free)}'),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: (need / free).clamp(0, 1).toDouble(),
            minHeight: 8,
          ),
          if (need > free) Text('Over by ${minutes(need - free)}'),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                widget.deps.store.change('Plan the day', () {
                  for (final t in _candidates) {
                    final chosen = _picked.contains(t.id);
                    if (chosen && t.planned != _planner.day) {
                      _planner.update(t.id, {
                        'planned': dayKey(_planner.day),
                        'loose': null,
                      }, 'Plan');
                    } else if (!chosen && t.planned == _planner.day) {
                      _planner.update(t.id, {'planned': null}, 'Unplan');
                    }
                  }
                });
                Navigator.pop(context);
                undoBar(context, widget.deps, 'Day planned');
              },
              child: const Text('Start the day'),
            ),
          ),
        ],
      ),
      children: [
        Text('Free time today', style: Theme.of(context).textTheme.bodySmall),
        Choices<int>(
          options: {
            for (final h in [2, 4, 6, 8]) h * 60: '${h}h',
          },
          value: free,
          onSelected: (v) =>
              setState(() => widget.deps.store.setSetting('freeMinutes', '$v')),
        ),
        TextButton(
          onPressed: () {
            _planner.lowEnergyDay();
            Navigator.pop(context);
            undoBar(context, widget.deps, 'Kept only what matters');
          },
          child: const Text('Low-energy day'),
        ),
        if (_candidates.isEmpty) const Empty('No open tasks.'),
        for (final t in _candidates)
          CheckboxListTile(
            key: Key('pick-${t.title}'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(t.title),
            subtitle: Text(taskMeta(t, _planner.day)),
            value: _picked.contains(t.id),
            onChanged: (on) =>
                setState(() => on! ? _picked.add(t.id) : _picked.remove(t.id)),
          ),
      ],
    );
  }
}
