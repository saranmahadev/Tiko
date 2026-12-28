import 'package:material_ui/material_ui.dart';

import '../domain/cue.dart';
import '../app/deps.dart';
import '../domain/capacity.dart';
import '../domain/day.dart';
import '../domain/task.dart';
import '../tasks/task_screen.dart';
import '../ui/common.dart';

Widget _card(BuildContext context, Deps deps, Task t) => Panel(
  onTap: () => push(context, TaskScreen(deps: deps, id: t.id)),
  child: Text(t.title),
);

/// Columns by status, project or tag; long-press a card to drag it.
class Board extends StatefulWidget {
  const Board({super.key, required this.deps});

  final Deps deps;

  @override
  State<Board> createState() => _BoardState();
}

class _BoardState extends State<Board> {
  String _by = 'status';

  /// The project whose sections are shown.
  String? _project;

  List<Project> get _sectioned => [
    for (final p in deps.planner.projects())
      if (p.sections.isNotEmpty) p,
  ];

  Project? get _chosen =>
      _sectioned.where((p) => p.id == _project).firstOrNull ??
      _sectioned.firstOrNull;

  Deps get deps => widget.deps;

  /// (id, label) of each column.
  List<(String, String)> _columns(List<Task> tasks) => switch (_by) {
    'project' => [
      ('', 'Inbox'),
      for (final p in deps.planner.projects()) (p.id, p.name),
    ],
    'tag' => [
      ('', 'No tag'),
      for (final tag in {for (final t in tasks) ...t.tags}) (tag, '#$tag'),
    ],
    'section' => [
      if (_chosen case final p?) ...[
        ('', 'No section'),
        for (final s in p.sections) (s, s),
      ],
    ],
    _ => const [
      ('open', 'To do'),
      ('doing', 'Doing'),
      ('waiting', 'Waiting'),
      ('done', 'Done'),
    ],
  };

  bool _in(Task t, String column) => switch (_by) {
    'project' => (t.projectId ?? '') == column,
    'tag' => column.isEmpty ? t.tags.isEmpty : t.tags.contains(column),
    'section' => t.projectId == _chosen?.id && t.section == column,
    _ => t.status == column,
  };

  void _move(String id, String column) {
    final planner = deps.planner;
    switch (_by) {
      case 'project':
        planner.update(id, {'projectId': column.isEmpty ? null : column});
      case 'tag':
        planner.update(id, {
          'tags': column.isEmpty
              ? null
              : {column, ...planner.task(id)!.tags.skip(1)}.toList(),
        });
      case 'section':
        planner.update(id, {'section': column.isEmpty ? null : column});
      default:
        column == 'done'
            ? planner.complete(id)
            : planner.update(id, {'status': column, 'completedAt': null});
    }
  }

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final tasks = deps.planner
        .tasks()
        .where((t) => !t.someday && !t.event && (_by == 'status' || !t.closed))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Board')),
      body: Column(
        children: [
          Choices<String>(
            options: const {
              'status': 'Status',
              'project': 'Project',
              'tag': 'Tag',
              'section': 'Section',
            },
            value: _by,
            onSelected: (v) => setState(() => _by = v!),
          ),
          if (_by == 'section')
            _sectioned.isEmpty
                ? const Empty('Add sections to a project to see them here.')
                : Choices<String>(
                    options: {for (final p in _sectioned) p.id: p.name},
                    value: _chosen?.id,
                    onSelected: (v) => setState(() => _project = v),
                  ),
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(12),
              children: [
                for (final (column, label) in _columns(tasks))
                  DragTarget<String>(
                    onAcceptWithDetails: (d) => _move(d.data, column),
                    builder: (context, over, _) => SizedBox(
                      width: 260,
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        children: [
                          Section(label),
                          for (final t
                              in tasks.where((t) => _in(t, column)).take(50))
                            LongPressDraggable<String>(
                              data: t.id,
                              onDragStarted: () => deps.cues.play(Cue.pick),
                              onDragEnd: (_) => deps.cues.play(Cue.drop),
                              feedback: SizedBox(
                                width: 240,
                                child: Material(child: _card(context, deps, t)),
                              ),
                              child: _card(context, deps, t),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  });
}

/// Important (priority 1 or 2) against urgent (deadline within 3 days).
class Matrix extends StatelessWidget {
  const Matrix({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    bool important(Task t) => t.priority == 1 || t.priority == 2;
    bool urgent(Task t) =>
        t.deadline != null && daysBetween(planner.day, t.deadline!) <= 3;
    final open = planner.open();
    return Screen(
      title: 'Matrix',
      children: [
        for (final (label, i, u) in const [
          ('Do now: important and urgent', true, true),
          ('Schedule: important', true, false),
          ('Fit in: urgent', false, true),
          ('Let go: neither', false, false),
        ]) ...[
          Section(label),
          for (final t in open.where(
            (t) => important(t) == i && urgent(t) == u,
          ))
            _card(context, deps, t),
        ],
      ],
    );
  });
}

/// Two weeks of bars from start or planned day to the deadline.
class Timeline extends StatelessWidget {
  const Timeline({super.key, required this.deps});

  final Deps deps;

  static const _span = 14;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final color = Theme.of(context).colorScheme.primary;
    final dated = planner
        .tasks()
        .where((t) => !t.closed && (t.planned != null || t.deadline != null))
        .toList();
    return Screen(
      title: 'Timeline',
      children: [
        Text('Next $_span days', style: Theme.of(context).textTheme.bodySmall),
        for (final t in dated)
          () {
            final from = daysBetween(
              planner.day,
              t.start ?? t.planned ?? t.deadline!,
            ).clamp(0, _span - 1);
            final to = daysBetween(
              planner.day,
              t.deadline ?? t.planned!,
            ).clamp(from, _span - 1);
            return InkWell(
              onTap: () => push(context, TaskScreen(deps: deps, id: t.id)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.title),
                    if (t.blockedBy.isNotEmpty)
                      Text(
                        'after ${[for (final b in t.blockedBy) ?planner.task(b)?.title].join(', ')}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (from > 0) Spacer(flex: from),
                        Expanded(
                          flex: to - from + 1,
                          child: Container(height: 10, color: color),
                        ),
                        if (to < _span - 1) Spacer(flex: _span - 1 - to),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }(),
      ],
    );
  });
}

class TableView extends StatefulWidget {
  const TableView({super.key, required this.deps});

  final Deps deps;

  @override
  State<TableView> createState() => _TableViewState();
}

class _TableViewState extends State<TableView> {
  int _sort = 0;

  @override
  Widget build(BuildContext context) => Watch(widget.deps, (context) {
    final planner = widget.deps.planner;
    String date(DateTime? d) => d == null ? '' : dayKey(d);
    final rows = [
      for (final t in planner.tasks().where((t) => !t.closed))
        (
          t,
          [
            t.title,
            planner.project(t.projectId)?.name ?? '',
            date(t.planned),
            date(t.deadline),
            t.priority == 0 ? '' : '${t.priority}',
            t.estimate == null ? '' : minutes(t.estimate ?? defaultEstimate),
          ],
        ),
    ]..sort((a, b) => a.$2[_sort].compareTo(b.$2[_sort]));
    return Scaffold(
      appBar: AppBar(title: const Text('Table')),
      body: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            sortColumnIndex: _sort,
            showCheckboxColumn: false,
            columns: [
              for (final h in const [
                'Task',
                'Project',
                'Planned',
                'Deadline',
                'Priority',
                'Estimate',
              ])
                DataColumn(
                  label: Text(h),
                  onSort: (i, _) => setState(() => _sort = i),
                ),
            ],
            rows: [
              for (final (t, cells) in rows)
                DataRow(
                  onSelectChanged: (_) =>
                      push(context, TaskScreen(deps: widget.deps, id: t.id)),
                  cells: [for (final c in cells) DataCell(Text(c))],
                ),
            ],
          ),
        ),
      ),
    );
  });
}

/// Only the best next task.
class OneThing extends StatelessWidget {
  const OneThing({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final best = suggest(
      planner.open(),
      planner.day,
      minutes: 24 * 60,
    ).firstOrNull?.$1;
    return Screen(
      title: 'One thing',
      children: [
        if (best == null)
          const Empty('Nothing waiting. Enjoy it.')
        else ...[
          const SizedBox(height: 80),
          Text(
            best.title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 32),
          FilledButton(
            onPressed: () {
              planner.complete(best.id);
              undoBar(context, deps, 'Done: ${best.title}');
            },
            child: const Text('Done'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => push(context, TaskScreen(deps: deps, id: best.id)),
            child: const Text('Open'),
          ),
        ],
      ],
    );
  });
}
