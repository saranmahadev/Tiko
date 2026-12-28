import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/day.dart';
import '../domain/repeat.dart';
import '../ui/common.dart';
import 'reminder_editor.dart';
import 'repeat_editor.dart';

/// Every field of a task.
class TaskForm extends StatefulWidget {
  const TaskForm({super.key, required this.deps, required this.id});

  final Deps deps;
  final String id;

  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {
  late final _old = widget.deps.planner.task(widget.id)!;
  late final _changes = <String, dynamic>{};

  Object? _value(String key) =>
      _changes.containsKey(key) ? _changes[key] : _old.doc[key];

  void _set(String key, Object? v) => setState(() => _changes[key] = v);

  Widget _text(String key, String label, {String? initial, int lines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextFormField(
          key: Key(key),
          initialValue: initial ?? _value(key) as String? ?? '',
          minLines: lines,
          maxLines: lines == 1 ? 1 : null,
          decoration: InputDecoration(labelText: label),
          onChanged: (v) => _changes[key] = v.trim().isEmpty ? null : v.trim(),
        ),
      );

  Widget _date(String key, String label) {
    final d = parseDay(_value(key));
    final today = widget.deps.planner.day;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(d == null ? 'Not set' : shortDay(d, today)),
      trailing: d == null
          ? const Icon(Icons.event)
          : IconButton(
              tooltip: 'Clear $label',
              onPressed: () => _set(key, null),
              icon: const Icon(Icons.close),
            ),
      onTap: () async {
        final picked = await pickDay(context, d ?? today);
        if (picked != null) {
          _set(key, dayKey(picked));
          if (key == 'planned') _set('loose', null);
        }
      },
    );
  }

  void _save() {
    final changes = {..._changes};
    final tags = changes['tags'];
    if (tags is String) {
      changes['tags'] = [
        for (final t in tags.split(','))
          if (t.trim().isNotEmpty) t.trim().replaceFirst('#', ''),
      ];
    }
    if (changes['title'] == null && changes.containsKey('title')) {
      changes.remove('title');
    }
    widget.deps.planner.update(widget.id, changes);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final planner = widget.deps.planner;
    final projects = planner.projects().toList();
    final repeat = _value('repeat') as Map?;
    final reminders = (_value('reminders') as List? ?? const []);
    return Screen(
      title: 'All fields',
      footer: FilledButton(
        key: const Key('save'),
        onPressed: _save,
        child: const Text('Save task'),
      ),
      children: [
        _text('title', 'Title'),
        _text('notes', 'Notes', lines: 3),
        _text(
          'tags',
          'Tags, separated by commas',
          initial: _old.tags.join(', '),
        ),
        const Section('Dates'),
        _date('start', 'Start (hidden until then)'),
        _date('planned', 'Planned (your intention)'),
        _date('deadline', 'Deadline (real consequence)'),
        Choices<String>(
          options: const {'week': 'This week', 'month': 'This month'},
          value: _value('loose') as String?,
          clearable: true,
          onSelected: (v) {
            _set('loose', v);
            if (v != null) _set('planned', dayKey(planner.day));
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('In the evening'),
          value: _value('evening') as bool? ?? false,
          onChanged: (v) => _set('evening', v),
        ),
        Link(
          'Repeat',
          value: repeat == null
              ? 'Never'
              : Repeat.fromDoc(Map<String, dynamic>.from(repeat)).label,
          onTap: () async {
            final result = await push<Map<String, dynamic>>(
              context,
              RepeatEditor(
                initial: repeat == null
                    ? null
                    : Map<String, dynamic>.from(repeat),
              ),
            );
            if (result != null) _set('repeat', result.isEmpty ? null : result);
          },
        ),
        Link(
          'Reminders',
          value: '${reminders.length}',
          onTap: () async {
            final result = await push<List<Map<String, dynamic>>>(
              context,
              ReminderEditor(
                initial: [
                  for (final r in reminders)
                    Map<String, dynamic>.from(r as Map),
                ],
              ),
            );
            if (result != null) _set('reminders', result);
          },
        ),
        const Section('Priority'),
        Choices<int>(
          options: const {1: '1 Urgent', 2: '2', 3: '3', 4: '4'},
          value: _value('priority') as int?,
          clearable: true,
          onSelected: (v) => _set('priority', v),
        ),
        const Section('Estimate'),
        Choices<int>(
          options: {
            for (final m in [5, 15, 30, 60, 90, 120, 240]) m: minutes(m),
          },
          value: _value('estimate') as int?,
          clearable: true,
          onSelected: (v) => _set('estimate', v),
        ),
        const Section('Energy'),
        Choices<String>(
          options: const {'low': 'Low', 'high': 'High'},
          value: _value('energy') as String?,
          clearable: true,
          onSelected: (v) => _set('energy', v),
        ),
        const Section('Place'),
        Choices<String>(
          options: same(['Home', 'Desk', 'Errand', 'Phone']),
          value: _value('place') as String?,
          clearable: true,
          onSelected: (v) => _set('place', v),
        ),
        const Section('Status'),
        Choices<String>(
          options: const {
            'open': 'Open',
            'doing': 'Doing',
            'waiting': 'Waiting',
            'done': 'Done',
            'dropped': 'Dropped',
          },
          value: _value('status') as String? ?? 'open',
          onSelected: (v) => _set('status', v),
        ),
        _text('waitingFor', 'Waiting for (who or what)'),
        _date('followUp', 'Chase on'),
        const Section('Project'),
        Choices<String>(
          options: {'': 'Inbox', for (final p in projects) p.id: p.name},
          value: _value('projectId') as String? ?? '',
          onSelected: (v) => _set('projectId', v == '' ? null : v),
        ),
        if (widget.deps.mode == 'power') ...[
          const Section('Blocked by'),
          Wrap(
            spacing: 8,
            children: [
              for (final other in planner.tasks().where(
                (t) =>
                    t.id != widget.id &&
                    (!t.closed && (t.projectId == _old.projectId) ||
                        _old.blockedBy.contains(t.id)),
              ))
                FilterChip(
                  label: Text(other.title),
                  selected: ((_value('blockedBy') as List?) ?? const [])
                      .contains(other.id),
                  onSelected: (on) => _set('blockedBy', [
                    ...((_value('blockedBy') as List?) ?? const []).where(
                      (x) => x != other.id,
                    ),
                    if (on) other.id,
                  ]),
                ),
            ],
          ),
          const Section('Custom fields'),
          for (final MapEntry(key: name, value: v)
              in ((_value('custom') as Map?) ?? const {}).entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('$name: $v'),
              trailing: IconButton(
                tooltip: 'Remove $name',
                icon: const Icon(Icons.close),
                onPressed: () => _set(
                  'custom',
                  {...(_value('custom') as Map)}..remove(name),
                ),
              ),
            ),
          TextButton(
            onPressed: () async {
              final line = await askText(context, 'Field, as name: value');
              if (line == null || !line.contains(':')) return;
              final i = line.indexOf(':');
              _set('custom', {
                ...?(_value('custom') as Map?),
                line.substring(0, i).trim(): line.substring(i + 1).trim(),
              });
            },
            child: const Text('Add a field'),
          ),
        ],
      ],
    );
  }
}
