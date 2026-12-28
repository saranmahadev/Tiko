import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/day.dart';
import '../plan/rituals.dart';
import '../ui/common.dart';

class Journal extends StatefulWidget {
  const Journal({super.key, required this.deps});

  final Deps deps;

  @override
  State<Journal> createState() => _JournalState();
}

class _JournalState extends State<Journal> {
  late final _planner = widget.deps.planner;
  late String _text = _planner.journal(_planner.day)?['text'] as String? ?? '';
  late int? _mood = _planner.journal(_planner.day)?['mood'] as int?;

  @override
  Widget build(BuildContext context) => Guard(
    dirty: () {
      final saved = _planner.journal(_planner.day);
      return _text.trim() != (saved?['text'] as String? ?? '') ||
          _mood != saved?['mood'];
    },
    child: _screen(context),
  );

  Widget _screen(BuildContext context) => Watch(widget.deps, (context) {
    final entries = widget.deps.store.all('journal').toList()
      ..sort((a, b) => (b['id'] as String).compareTo(a['id'] as String));
    final done = _planner.doneOn(_planner.day);
    return Screen(
      title: 'Journal',
      children: [
        TextFormField(
          key: const Key('entry'),
          initialValue: _text,
          minLines: 4,
          maxLines: null,
          decoration: const InputDecoration(labelText: 'Today'),
          onChanged: (v) => _text = v,
        ),
        const SizedBox(height: 8),
        Choices<int>(
          options: moods,
          value: _mood,
          clearable: true,
          onSelected: (v) => setState(() => _mood = v),
        ),
        if (done.isNotEmpty)
          Text('Done today: ${done.map((t) => t.title).join(', ')}'),
        const SizedBox(height: 8),
        FilledButton(
          key: const Key('save'),
          onPressed: () {
            _planner.writeJournal(_planner.day, _text.trim(), _mood);
            FocusManager.instance.primaryFocus?.unfocus();
            say(context, 'Saved');
          },
          child: const Text('Save entry'),
        ),
        for (final e
            in entries
                .where((e) => e['id'] != dayKey(_planner.day))
                .take(60)) ...[
          Section(
            shortDay(parseDay(e['id'])!, _planner.day),
            trailing: moods[e['mood']],
          ),
          Text(e['text'] as String),
        ],
      ],
    );
  });
}
