import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/day.dart';
import '../domain/insight.dart';
import '../domain/repeat.dart';
import '../ui/common.dart';
import 'bulk_add.dart';

Future<void> showAddSheet(BuildContext context, Deps deps, {String? initial}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: AddSheet(deps: deps, initial: initial),
      ),
    );

enum _Slot { when, duration, project, priority }

/// The guided sentence and the quick forms.
class AddSheet extends StatefulWidget {
  const AddSheet({super.key, required this.deps, this.initial});

  final Deps deps;
  final String? initial;

  @override
  State<AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<AddSheet> {
  late final _title = TextEditingController(text: widget.initial);
  final _amount = TextEditingController();
  bool _form = false;
  var _slot = _Slot.when;
  String? _when;
  DateTime? _picked;
  int? _duration;
  String? _projectId;
  bool _projectChosen = false;
  int? _priority;
  String _kind = 'Task';
  String _repeat = 'Never';
  List<String>? _tags;

  static const _whens = [
    'Today', 'Tonight', 'Tomorrow', 'Weekend', 'Next week', 'Pick date', //
  ];
  static const _durations = {
    5: '5 min',
    15: '15 min',
    30: '30 min',
    60: '1 hour',
    120: '2 hours',
  };
  static const _priorities = {
    1: 'Urgent',
    2: 'Important',
    3: 'Normal',
    4: 'Whenever',
  };

  Deps get deps => widget.deps;
  DateTime get today => deps.planner.day;

  DateTime? get _date => switch (_when) {
    'Today' || 'Tonight' => today,
    'Tomorrow' => addDays(today, 1),
    'Weekend' => addDays(today, (6 - today.weekday) % 7),
    'Next week' => addDays(today, 8 - today.weekday),
    'Pick date' => _picked,
    _ => null,
  };

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _chooseWhen(String? w) async {
    if (w == 'Pick date') {
      _picked = await pickDay(context, today);
      if (_picked == null || !mounted) return;
    }
    setState(() {
      _when = w;
      _slot = _Slot.duration;
    });
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final planner = deps.planner;
    if (_form && _kind == 'Habit') {
      deps.store.put('habit', {
        'id': deps.store.newId(),
        'name': title,
        'measure': 'yes',
        'target': 1,
        'perWeek': 7,
        'days': <String, int>{},
        'rest': <String>[],
      });
    } else {
      final due = _form && (_kind == 'Bill');
      final date = _date ?? (due ? today : null);
      planner.add(title, {
        if (date != null) (due ? 'deadline' : 'planned'): dayKey(date),
        if (_when == 'Tonight') 'evening': true,
        'estimate': _duration,
        'projectId': _projectId,
        'priority': _priority,
        'tags': _tags,
        if (_form && _repeat != 'Never')
          'repeat': Repeat(
            unit: switch (_repeat) {
              'Daily' => 'day',
              'Weekly' => 'week',
              'Yearly' => 'year',
              _ => 'month',
            },
            anchorDay: date?.day,
          ).toDoc(),
        if (_form && _kind == 'Bill') ...{
          'tags': ['bill'],
          if (_amount.text.isNotEmpty)
            'custom': {'Amount': _amount.text.trim()},
        },
        if (_form && _kind == 'Call') ...{
          'place': 'Phone',
          'tags': ['call'],
        },
        if (_form && _kind == 'Errand') ...{'place': 'Errand'},
      });
    }
    Navigator.pop(context);
    undoBar(context, deps, 'Added');
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'New task',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'Add many at once',
              onPressed: () async {
                final nav = Navigator.of(context);
                nav.pop();
                await nav.push(
                  MaterialPageRoute<void>(builder: (_) => BulkAdd(deps: deps)),
                );
              },
              icon: const Icon(Icons.format_list_bulleted),
            ),
            IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('Guided')),
            ButtonSegment(value: true, label: Text('Form')),
          ],
          selected: {_form},
          onSelectionChanged: (v) => setState(() => _form = v.single),
        ),
        const SizedBox(height: 12),
        ...(_form ? _quickForm() : _guided()),
        ..._hints(),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const Key('save'),
            onPressed: _save,
            child: Text(_form ? 'Save ${_kind.toLowerCase()}' : 'Add task'),
          ),
        ),
      ],
    ),
  );

  /// A duplicate warning and fields learnt from past tasks.
  List<Widget> _hints() {
    final title = _title.text.trim();
    if (title.isEmpty || (_form && _kind == 'Habit')) return const [];
    final planner = deps.planner;
    final tasks = planner.tasks().toList();
    final twin = duplicateOf(tasks, title);
    final s = suggestFields(tasks, title);
    final project = planner.project(s?.projectId);
    final parts = [
      if (project != null && _projectId == null) project.name,
      if (s?.estimate != null && _duration == null) minutes(s!.estimate!),
      if (s != null && _tags == null) ...s.tags.map((t) => '#$t'),
    ];
    return [
      if (twin != null) Text('Already on your list: ${twin.title}'),
      if (parts.isNotEmpty)
        ActionChip(
          key: const Key('suggestion'),
          avatar: const Icon(Icons.auto_awesome_outlined),
          label: Text('Use ${parts.join(' · ')}'),
          onPressed: () => setState(() {
            _duration ??= s!.estimate;
            if (project != null && _projectId == null) {
              _projectId = project.id;
              _projectChosen = true;
            }
            _tags ??= s!.tags.isEmpty ? null : s.tags;
          }),
        ),
    ];
  }

  Widget _field(String label, {TextInputType? type}) => TextField(
    key: const Key('title'),
    controller: _title,
    autofocus: true,
    onChanged: (_) => setState(() {}),
    keyboardType: type,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(labelText: label),
    onSubmitted: (_) => _save(),
  );

  List<Widget> _guided() {
    final projects = deps.planner.projects().toList();
    Widget slot(_Slot s, String text, bool filled) => ChoiceChip(
      key: Key('slot-${s.name}'),
      label: Text(filled ? text : '$text?'),
      selected: _slot == s,
      onSelected: (_) => setState(() => _slot = s),
    );
    Widget word(String w) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(w),
    );
    return [
      _field('I need to'),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          slot(
            _Slot.when,
            _when == 'Pick date' ? shortDay(_picked!, today) : _when ?? 'when',
            _when != null,
          ),
          word('for'),
          slot(
            _Slot.duration,
            _duration == null ? 'how long' : minutes(_duration!),
            _duration != null,
          ),
          word('in'),
          slot(
            _Slot.project,
            _projectChosen
                ? deps.planner.project(_projectId)?.name ?? 'Inbox'
                : 'which project',
            _projectChosen,
          ),
          word('as'),
          slot(
            _Slot.priority,
            _priority == null
                ? 'priority'
                : _priorities[_priority]!.toLowerCase(),
            _priority != null,
          ),
        ],
      ),
      const SizedBox(height: 8),
      Panel(
        child: switch (_slot) {
          _Slot.when => Choices<String>(
            options: same(_whens),
            value: _when,
            onSelected: _chooseWhen,
          ),
          _Slot.duration => Choices<int>(
            options: _durations,
            value: _duration,
            onSelected: (v) => setState(() {
              _duration = v;
              _slot = _Slot.project;
            }),
          ),
          _Slot.project => Choices<String>(
            options: {'': 'No project', for (final p in projects) p.id: p.name},
            value: _projectChosen ? _projectId ?? '' : null,
            onSelected: (v) => setState(() {
              _projectId = v == '' ? null : v;
              _projectChosen = true;
              _slot = _Slot.priority;
            }),
          ),
          _Slot.priority => Choices<int>(
            options: _priorities,
            value: _priority,
            onSelected: (v) => setState(() => _priority = v),
          ),
        },
      ),
    ];
  }

  List<Widget> _quickForm() => [
    Choices<String>(
      options: same(['Task', 'Bill', 'Errand', 'Call', 'Habit']),
      value: _kind,
      onSelected: (v) => setState(() {
        _kind = v!;
        _repeat = v == 'Bill' ? 'Monthly' : 'Never';
      }),
    ),
    const SizedBox(height: 12),
    _field(switch (_kind) {
      'Call' => 'Who to call',
      'Habit' => 'I want to',
      _ => 'What is it for?',
    }),
    if (_kind == 'Bill') ...[
      const SizedBox(height: 12),
      TextField(
        key: const Key('amount'),
        controller: _amount,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Amount'),
      ),
    ],
    if (_kind != 'Habit') ...[
      Section(_kind == 'Bill' ? 'Deadline' : 'When'),
      Choices<String>(
        options: same(_whens),
        value: _when,
        onSelected: _chooseWhen,
        clearable: true,
      ),
    ],
    if (_kind == 'Bill' || _kind == 'Task') ...[
      const Section('Repeats'),
      Choices<String>(
        options: same(['Never', 'Daily', 'Weekly', 'Monthly', 'Yearly']),
        value: _repeat,
        onSelected: (v) => setState(() => _repeat = v!),
      ),
    ],
  ];
}
