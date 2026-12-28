import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/day.dart';
import '../ui/common.dart';

/// One screen to move, park or drop everything that slipped.
class FreshStart extends StatefulWidget {
  const FreshStart({super.key, required this.deps});

  final Deps deps;

  @override
  State<FreshStart> createState() => _FreshStartState();
}

class _FreshStartState extends State<FreshStart> {
  final _choices = <String, String>{};

  @override
  Widget build(BuildContext context) {
    final planner = widget.deps.planner;
    final slipped = planner.slipped();
    return Screen(
      title: 'Fresh start',
      footer: FilledButton(
        onPressed: _choices.isEmpty
            ? null
            : () {
                planner.freshStart(_choices);
                Navigator.pop(context);
                undoBar(context, widget.deps, 'Re-planned');
              },
        child: const Text('Apply choices'),
      ),
      children: [
        Text(
          '${slipped.length} task${slipped.length == 1 ? '' : 's'} moved past '
          'the planned day. Nothing is wrong. Choose what happens next.',
        ),
        TextButton(
          onPressed: () {
            planner.spread(slipped);
            Navigator.pop(context);
            undoBar(context, widget.deps, 'Spread over the week');
          },
          child: const Text('Spread them all over next week'),
        ),
        for (final t in slipped)
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.title, style: Theme.of(context).textTheme.titleMedium),
                Text(
                  'Planned ${shortDay(t.planned!, planner.day)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                TextButton(
                  onPressed: () async {
                    final step = await askText(
                      context,
                      'A smaller first step for today',
                    );
                    if (step == null || step.isEmpty || !mounted) return;
                    setState(() {
                      _choices.remove(t.id);
                      planner.shrink(t.id, step);
                    });
                  },
                  child: Text('Shrink ${t.title}'),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final (value, label) in const [
                      ('today', 'Today'),
                      ('later', 'Later'),
                      ('someday', 'Someday'),
                      ('drop', 'Drop'),
                    ])
                      ChoiceChip(
                        key: Key('${t.title}-$label'),
                        label: Text(label),
                        selected: _choices[t.id] == value,
                        onSelected: (_) =>
                            setState(() => _choices[t.id] = value),
                      ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
