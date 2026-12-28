import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/task.dart';
import '../tasks/project_screen.dart';
import '../ui/common.dart';

const moods = {1: 'Rough', 2: 'Low', 3: 'Okay', 4: 'Good', 5: 'Great'};

/// Close the day: roll over, one line, a mood.
class Shutdown extends StatefulWidget {
  const Shutdown({super.key, required this.deps});

  final Deps deps;

  @override
  State<Shutdown> createState() => _ShutdownState();
}

class _ShutdownState extends State<Shutdown> {
  late final _planner = widget.deps.planner;
  late String _line = _planner.journal(_planner.day)?['text'] as String? ?? '';
  late int? _mood = _planner.journal(_planner.day)?['mood'] as int?;

  @override
  Widget build(BuildContext context) => Guard(
    dirty: () =>
        _line.trim() !=
        (_planner.journal(_planner.day)?['text'] as String? ?? ''),
    child: _screen(context),
  );

  Widget _screen(BuildContext context) => Watch(widget.deps, (context) {
    final open = [
      ..._planner.today(evening: false),
      ..._planner.today(evening: true),
    ];
    return Screen(
      title: 'Shutdown',
      footer: FilledButton(
        onPressed: () {
          _planner.shutdown(_line.trim(), _mood);
          Navigator.pop(context);
          undoBar(context, widget.deps, 'Day closed');
        },
        child: const Text('Close the day'),
      ),
      children: [
        Text('${_planner.doneOn(_planner.day).length} finished today.'),
        if (open.isNotEmpty)
          Section('Moves to tomorrow', trailing: '${open.length}'),
        for (final t in open) TaskRow(widget.deps, t),
        const Section('One line about today'),
        TextFormField(
          initialValue: _line,
          decoration: const InputDecoration(labelText: 'How did it go?'),
          onChanged: (v) => _line = v,
        ),
        const Section('Mood'),
        Choices<int>(
          options: moods,
          value: _mood,
          clearable: true,
          onSelected: (v) => setState(() => _mood = v),
        ),
      ],
    );
  });
}

/// Five short stops through everything that can go stale.
class WeeklyReview extends StatefulWidget {
  const WeeklyReview({super.key, required this.deps});

  final Deps deps;

  @override
  State<WeeklyReview> createState() => _WeeklyReviewState();
}

class _WeeklyReviewState extends State<WeeklyReview> {
  int _step = 0;

  @override
  Widget build(BuildContext context) => Watch(widget.deps, (context) {
    final planner = widget.deps.planner;
    List<Widget> rows(List<Task> tasks) => [
      if (tasks.isEmpty) const Empty('All clear.'),
      for (final t in tasks) TaskRow(widget.deps, t, showDay: true),
    ];
    final steps = <(String, String, List<Widget> Function())>[
      (
        'Inbox',
        'Give each item a day, a project or the bin.',
        () => rows(planner.inbox()),
      ),
      ('Slipped', 'Re-plan or let go.', () => rows(planner.slipped())),
      (
        'Stalled projects',
        'No next step is scheduled.',
        () => [
          if (planner.stalled().isEmpty) const Empty('All clear.'),
          for (final p in planner.stalled())
            Link(
              p.name,
              onTap: () =>
                  push(context, ProjectScreen(deps: widget.deps, id: p.id)),
            ),
        ],
      ),
      ('Waiting for', 'Who needs a nudge?', () => rows(planner.waiting())),
      ('Someday', 'Anything ready to start?', () => rows(planner.someday())),
    ];
    final done = _step == steps.length;
    return Screen(
      title: 'Weekly review',
      footer: FilledButton(
        key: const Key('next'),
        onPressed: () {
          if (done) {
            widget.deps.store.setSetting(
              'lastReview',
              planner.day.toIso8601String(),
            );
            Navigator.pop(context);
          } else {
            setState(() => _step++);
          }
        },
        child: Text(done ? 'Finish' : 'Next'),
      ),
      children: [
        LinearProgressIndicator(value: _step / steps.length),
        if (done)
          const Empty('Review finished')
        else ...[
          const SizedBox(height: 12),
          Text(steps[_step].$1, style: Theme.of(context).textTheme.titleLarge),
          Text(steps[_step].$2),
          ...steps[_step].$3(),
        ],
      ],
    );
  });
}
