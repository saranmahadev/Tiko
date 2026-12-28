import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../domain/cue.dart';
import '../app/deps.dart';
import '../data/life.dart';
import '../domain/outline.dart';
import '../ui/common.dart';
import 'timer_text.dart';

class Routines extends StatelessWidget {
  const Routines({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final all = deps.store.all('routine').toList();
    return Screen(
      title: 'Routines',
      footer: FilledButton(
        onPressed: () => push(context, NewRoutine(deps: deps)),
        child: const Text('New routine'),
      ),
      children: [
        if (all.isEmpty)
          const Empty('A routine is a short list you run in order.'),
        for (final r in all)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(r['name'] as String),
            subtitle: Text('${(r['steps'] as List).length} steps'),
            trailing: IconButton(
              tooltip: 'Delete routine',
              icon: const Icon(Icons.close),
              onPressed: () {
                deps.store.remove('routine', r['id'] as String);
                undoBar(context, deps, 'Routine deleted');
              },
            ),
            onTap: () => push(
              context,
              RunRoutine(
                deps: deps,
                name: r['name'] as String,
                steps: [
                  for (final s in r['steps'] as List)
                    ((s as Map)['title'] as String, s['minutes'] as int),
                ],
              ),
            ),
          ),
      ],
    );
  });
}

class NewRoutine extends StatefulWidget {
  const NewRoutine({super.key, required this.deps});

  final Deps deps;

  @override
  State<NewRoutine> createState() => _NewRoutineState();
}

class _NewRoutineState extends State<NewRoutine> {
  String _name = '';
  String _steps = '';

  @override
  Widget build(BuildContext context) => Guard(
    dirty: () => '$_name$_steps'.trim().isNotEmpty,
    child: _screen(context),
  );

  Widget _screen(BuildContext context) => Screen(
    title: 'New routine',
    footer: FilledButton(
      onPressed: () {
        final steps = [
          for (final line in parseOutline(_steps))
            () {
              // "Stretch 5" means five minutes.
              final m = RegExp(r'^(.*?)\s+(\d{1,3})$').firstMatch(line.title);
              return m == null ? (line.title, 2) : (m[1]!, int.parse(m[2]!));
            }(),
        ];
        if (_name.trim().isEmpty || steps.isEmpty) {
          say(context, 'Give it a name and at least one step.');
          return;
        }
        Life(widget.deps.store).addRoutine(_name.trim(), steps);
        Navigator.pop(context);
      },
      child: const Text('Save routine'),
    ),
    children: [
      TextField(
        decoration: const InputDecoration(labelText: 'Name'),
        onChanged: (v) => _name = v,
      ),
      const SizedBox(height: 12),
      TextField(
        minLines: 6,
        maxLines: null,
        decoration: const InputDecoration(
          labelText: 'One step per line, minutes at the end',
        ),
        onChanged: (v) => _steps = v,
      ),
    ],
  );
}

class RunRoutine extends StatefulWidget {
  const RunRoutine({
    super.key,
    required this.deps,
    required this.name,
    required this.steps,
  });

  final Deps deps;
  final String name;
  final List<(String, int)> steps;

  @override
  State<RunRoutine> createState() => _RunRoutineState();
}

class _RunRoutineState extends State<RunRoutine> {
  int _step = 0;
  late DateTime _since = widget.deps.store.clock();
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    widget.deps.cues.play(Cue.start);
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = _step >= widget.steps.length;
    final left = done
        ? Duration.zero
        : Duration(minutes: widget.steps[_step].$2) -
              widget.deps.store.clock().difference(_since);
    return Screen(
      title: widget.name,
      footer: FilledButton(
        key: const Key('next'),
        onPressed: () {
          if (done) {
            Navigator.pop(context);
          } else {
            // The press that ends the last step rings.
            if (_step == widget.steps.length - 1) {
              widget.deps.cues.play(Cue.finish);
            }
            setState(() {
              _step++;
              _since = widget.deps.store.clock();
            });
          }
        },
        child: Text(done ? 'Close' : 'Done, next'),
      ),
      children: [
        LinearProgressIndicator(value: _step / widget.steps.length),
        const SizedBox(height: 48),
        if (done)
          const Empty('Routine done')
        else ...[
          Text(
            widget.steps[_step].$1,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          Text(
            '${left.isNegative ? '+' : ''}${mmss(left)}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displaySmall,
          ),
        ],
      ],
    );
  }
}
