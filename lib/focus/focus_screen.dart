import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../domain/cue.dart';
import '../app/deps.dart';
import '../data/life.dart';
import '../domain/day.dart';
import '../ui/common.dart';
import 'focus_mode.dart';
import 'timer_text.dart';

/// A timer for one task. The start time is saved, so leaving is safe.
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key, required this.deps, this.taskId});

  final Deps deps;
  final String? taskId;

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  late final _life = Life(widget.deps.store);
  Timer? _tick;

  /// Start time of the session already rung.
  int? _rung;
  String _mode = 'Pomodoro';
  int _length = 25;

  Deps get deps => widget.deps;

  /// taskId, start in ms, length in minutes (0 counts up).
  (String, int, int)? get _running {
    final parts = deps.store.setting('focus')?.split('|');
    if (parts == null || parts.length != 3) return null;
    return (parts[0], int.parse(parts[1]), int.parse(parts[2]));
  }

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      final running = _running;
      if (running == null) return;
      final (_, start, length) = running;
      final over =
          length > 0 &&
          deps.store.clock().millisecondsSinceEpoch >= start + length * 60000;
      if (over && _rung != start) {
        _rung = start;
        deps.cues.play(Cue.finish);
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _stop((String, int, int) running) {
    final (taskId, start, _) = running;
    final seconds = (deps.store.clock().millisecondsSinceEpoch - start) ~/ 1000;
    final minutes = (seconds / 60).round();
    deps.store.setSetting('focus', '');
    if (minutes > 0) _life.logTime(taskId.isEmpty ? null : taskId, minutes);
    setState(() {});
    say(context, 'Logged ${minutes}m');
  }

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final running = _running;
    final taskId = running?.$1 ?? widget.taskId ?? '';
    final task = taskId.isEmpty ? null : deps.planner.task(taskId);
    final elapsed = running == null
        ? Duration.zero
        : deps.store.clock().difference(
            DateTime.fromMillisecondsSinceEpoch(running.$2),
          );
    final length = running?.$3 ?? (_mode == 'Stopwatch' ? 0 : _length);
    final shown = length == 0 ? elapsed : Duration(minutes: length) - elapsed;
    return Screen(
      title: 'Focus',
      children: [
        Text(
          task?.title ?? 'Open focus',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 32),
        Text(
          '${shown.isNegative ? '+' : ''}${mmss(shown)}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displaySmall
              ?.copyWith(fontSize: 72),
        ),
        const SizedBox(height: 32),
        if (running == null) ...[
          Center(
            child: Choices<String>(
              options: same(['Pomodoro', 'Custom', 'Stopwatch']),
              value: _mode,
              onSelected: (v) => setState(() {
                _mode = v!;
                if (v == 'Pomodoro') _length = 25;
              }),
            ),
          ),
          if (_mode == 'Custom')
            Slider(
              value: _length.toDouble(),
              min: 5,
              max: 120,
              divisions: 23,
              label: '${_length}m',
              onChanged: (v) => setState(() => _length = v.round()),
            ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('start'),
            onPressed: () {
              deps.store.setSetting(
                'focus',
                '$taskId|${deps.store.clock().millisecondsSinceEpoch}|$length',
              );
              deps.cues.play(Cue.start);
              setState(() {});
            },
            child: const Text('Start'),
          ),
        ] else ...[
          FilledButton(
            key: const Key('stop'),
            onPressed: () => _stop(running),
            child: const Text('Stop and log'),
          ),
          TextButton(
            key: const Key('focus-mode'),
            onPressed: () => push(
              context,
              FocusMode(
                deps: deps,
                title: task?.title ?? 'Open focus',
                start: DateTime.fromMillisecondsSinceEpoch(running.$2),
                length: running.$3,
              ),
            ),
            child: const Text('Focus mode'),
          ),
        ],
        const Section('Logged'),
        for (final s in _life.sessions().take(8))
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              deps.planner.task(s['taskId'] as String? ?? '')?.title ??
                  'Open focus',
            ),
            trailing: Text(minutes(s['minutes'] as int)),
            onTap: () async {
              final text = await askText(
                context,
                'Minutes',
                initial: '${s['minutes']}',
              );
              final m = int.tryParse(text ?? '');
              if (m != null && m >= 0) {
                _life.editSession(s['id'] as String, m);
              }
            },
          ),
      ],
    );
  });
}
