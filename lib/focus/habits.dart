import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/life.dart';
import '../data/store.dart';
import '../domain/day.dart';
import '../ui/common.dart';

class Habits extends StatelessWidget {
  const Habits({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final life = Life(deps.store);
    final habits = deps.store.all('habit').toList();
    return Screen(
      title: 'Habits',
      footer: FilledButton(
        onPressed: () => push(context, NewHabit(deps: deps)),
        child: const Text('New habit'),
      ),
      children: [
        if (habits.isEmpty) const Empty('Small things, done often.'),
        for (final Doc h in habits)
          () {
            final id = h['id'] as String;
            final value = life.value(h, life.day);
            final streak = life.streak(h);
            final unit = (h['perWeek'] as int) >= 7 ? 'day' : 'week';
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: h['measure'] == 'yes'
                  ? Checkbox(
                      semanticLabel: 'Done ${h['name']}',
                      value: value > 0,
                      onChanged: (v) => life.mark(id, life.day, v! ? 1 : 0),
                    )
                  : IconButton(
                      tooltip: 'Add to ${h['name']}',
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: () => life.mark(
                        id,
                        life.day,
                        value + (h['measure'] == 'minutes' ? 5 : 1),
                      ),
                    ),
              title: Text(h['name'] as String),
              subtitle: Text(
                [
                  if (h['measure'] != 'yes') '$value of ${h['target']}',
                  '$streak $unit${streak == 1 ? '' : 's'} in a row',
                ].join(' · '),
              ),
              onTap: () => push(context, HabitDetail(deps: deps, id: id)),
            );
          }(),
      ],
    );
  });
}

class NewHabit extends StatefulWidget {
  const NewHabit({super.key, required this.deps});

  final Deps deps;

  @override
  State<NewHabit> createState() => _NewHabitState();
}

class _NewHabitState extends State<NewHabit> {
  String _name = '';
  String _measure = 'yes';
  String _target = '';
  int _perWeek = 7;

  @override
  Widget build(BuildContext context) =>
      Guard(dirty: () => _name.trim().isNotEmpty, child: _screen(context));

  Widget _screen(BuildContext context) => Screen(
    title: 'New habit',
    footer: FilledButton(
      onPressed: () {
        if (_name.trim().isEmpty) {
          say(context, 'Give it a name first.');
          return;
        }
        Life(widget.deps.store).addHabit(
          _name.trim(),
          measure: _measure,
          target: _measure == 'yes' ? 1 : (int.tryParse(_target) ?? 1),
          perWeek: _perWeek,
        );
        Navigator.pop(context);
      },
      child: const Text('Save habit'),
    ),
    children: [
      TextField(
        decoration: const InputDecoration(labelText: 'I want to'),
        onChanged: (v) => _name = v,
      ),
      const Section('Measure'),
      Choices<String>(
        options: const {
          'yes': 'Yes or no',
          'count': 'Count',
          'minutes': 'Minutes',
        },
        value: _measure,
        onSelected: (v) => setState(() => _measure = v!),
      ),
      if (_measure != 'yes')
        TextField(
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Target per day'),
          onChanged: (v) => _target = v,
        ),
      const Section('How often'),
      Choices<int>(
        options: const {
          7: 'Daily',
          5: '5 a week',
          3: '3 a week',
          2: '2 a week',
          1: 'Weekly',
        },
        value: _perWeek,
        onSelected: (v) => setState(() => _perWeek = v!),
      ),
    ],
  );
}

class HabitDetail extends StatelessWidget {
  const HabitDetail({super.key, required this.deps, required this.id});

  final Deps deps;
  final String id;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final life = Life(deps.store);
    final h = deps.store.get('habit', id);
    if (h == null) return const Screen(title: 'Habit', children: []);
    final scheme = Theme.of(context).colorScheme;
    return Screen(
      title: h['name'] as String,
      actions: [
        IconButton(
          tooltip: 'Delete habit',
          icon: const Icon(Icons.delete_outline),
          onPressed: () {
            deps.store.remove('habit', id);
            Navigator.pop(context);
            undoBar(context, deps, 'Habit deleted');
          },
        ),
      ],
      children: [
        Text(
          'In a row: ${life.streak(h)}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text('Last 30 days: ${(life.rate(h) * 100).round()}%'),
        const Section('Last 5 weeks'),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 34; i >= 0; i--)
              () {
                final d = addDays(life.day, -i);
                final met = life.met(h, d), rest = life.resting(h, d);
                return InkWell(
                  onTap: () => life.mark(id, d, met ? 0 : h['target'] as int),
                  onLongPress: () => life.rest(id, d),
                  child: Semantics(
                    label:
                        '${dayKey(d)} ${met
                            ? 'done'
                            : rest
                            ? 'rest'
                            : 'not done'}',
                    child: Container(
                      margin: const EdgeInsets.all(3),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: met
                            ? scheme.primary
                            : scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        rest ? 'R' : '${d.day}',
                        style: TextStyle(
                          color: met ? scheme.onPrimary : scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                );
              }(),
          ],
        ),
        const Text('Tap a day to mark it. Long press for a rest day.'),
        TextButton(
          onPressed: () => life.rest(id, life.day),
          child: Text(
            life.resting(h, life.day) ? 'Cancel rest today' : 'Rest today',
          ),
        ),
      ],
    );
  });
}
