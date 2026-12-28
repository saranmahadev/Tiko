import 'package:material_ui/material_ui.dart';

import '../domain/repeat.dart';
import '../ui/common.dart';

/// Returns the repeat document, an empty map for "never", or null if closed.
class RepeatEditor extends StatefulWidget {
  const RepeatEditor({super.key, this.initial});

  final Map<String, dynamic>? initial;

  @override
  State<RepeatEditor> createState() => _RepeatEditorState();
}

class _RepeatEditorState extends State<RepeatEditor> {
  late final Repeat? _old = widget.initial == null
      ? null
      : Repeat.fromDoc(widget.initial!);
  late String _unit = _old?.unit ?? 'week';
  late int _every = _old?.every ?? 1;
  late bool _fromCompletion = _old?.fromCompletion ?? false;
  late final Set<int> _days = {...?_old?.weekdays};
  late String _rule = _old?.monthRule ?? 'day';
  late int? _left = _old?.left;
  late bool _paused = _old?.paused ?? false;

  bool _touched = false;

  @override
  void setState(VoidCallback fn) {
    _touched = true;
    super.setState(fn);
  }

  @override
  Widget build(BuildContext context) =>
      Guard(dirty: () => _touched, child: _screen(context));

  Widget _screen(BuildContext context) => Screen(
    title: 'Repeat',
    footer: FilledButton(
      onPressed: () => Navigator.pop(
        context,
        Repeat(
          unit: _unit,
          every: _every,
          fromCompletion: _fromCompletion,
          weekdays: _unit == 'week' ? (_days.toList()..sort()) : const [],
          monthRule: _unit == 'month' ? _rule : 'day',
          anchorDay: _old?.anchorDay,
          left: _left,
          paused: _paused,
        ).toDoc(),
      ),
      child: const Text('Done'),
    ),
    children: [
      const Section('Repeat from'),
      Choices<bool>(
        options: const {false: 'Fixed dates', true: 'When I finish'},
        value: _fromCompletion,
        onSelected: (v) => setState(() => _fromCompletion = v!),
      ),
      const Section('Unit'),
      Choices<String>(
        options: const {
          'day': 'Day',
          'week': 'Week',
          'month': 'Month',
          'year': 'Year',
        },
        value: _unit,
        onSelected: (v) => setState(() => _unit = v!),
      ),
      Section('Every $_every'),
      Slider(
        value: _every.toDouble(),
        min: 1,
        max: 30,
        divisions: 29,
        label: '$_every',
        onChanged: (v) => setState(() => _every = v.round()),
      ),
      if (_unit == 'week') ...[
        const Section('On'),
        Wrap(
          spacing: 8,
          children: [
            for (var d = 1; d <= 7; d++)
              FilterChip(
                label: Text(
                  const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][d -
                      1],
                ),
                selected: _days.contains(d),
                onSelected: (on) =>
                    setState(() => on ? _days.add(d) : _days.remove(d)),
              ),
          ],
        ),
      ],
      if (_unit == 'month') ...[
        const Section('On'),
        Choices<String>(
          options: const {
            'day': 'Same day',
            'lastDay': 'Last day',
            'lastWeekday': 'Last such weekday',
          },
          value: _rule,
          onSelected: (v) => setState(() => _rule = v!),
        ),
      ],
      const Section('Ends'),
      Choices<int>(
        options: const {-1: 'Never', 3: 'After 3 more', 12: 'After 12 more'},
        value: _left ?? -1,
        onSelected: (v) => setState(() => _left = v == -1 ? null : v),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Pause repeating'),
        value: _paused,
        onChanged: (v) => setState(() => _paused = v),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context, <String, dynamic>{}),
        child: const Text('Do not repeat'),
      ),
    ],
  );
}
