import 'package:material_ui/material_ui.dart';

import '../domain/cue.dart';
import '../app/deps.dart';
import '../domain/day.dart';
import '../domain/task.dart';
import '../tasks/task_screen.dart';
import '../ui/common.dart';

/// A month with the planned time per day.
class Calendar extends StatefulWidget {
  const Calendar({super.key, required this.deps});

  final Deps deps;

  @override
  State<Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<Calendar> {
  String _mode = 'month';
  late DateTime _month = DateTime(
    widget.deps.planner.day.year,
    widget.deps.planner.day.month,
  );

  int get _first =>
      int.tryParse(widget.deps.store.setting('weekStart') ?? '') ?? 1;

  /// Days from the start of the week to [d].
  int _into(DateTime d) => (d.weekday - _first + 7) % 7;

  late DateTime _week = addDays(
    widget.deps.planner.day,
    -_into(widget.deps.planner.day),
  );

  void _move(int by) => setState(() {
    switch (_mode) {
      case 'week':
        _week = addDays(_week, 7 * by);
      case 'year':
        _month = DateTime(_month.year + by, _month.month);
      default:
        _month = DateTime(_month.year, _month.month + by);
    }
  });

  @override
  Widget build(BuildContext context) => Watch(widget.deps, (context) {
    final planner = widget.deps.planner;
    final scheme = Theme.of(context).colorScheme;
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final blank = _into(_month);
    return Screen(
      title: switch (_mode) {
        'week' => 'Week of ${_week.day} ${monthNames[_week.month - 1]}',
        'year' => '${_month.year}',
        _ => '${monthNames[_month.month - 1]} ${_month.year}',
      },
      actions: [
        IconButton(
          tooltip: 'Earlier',
          icon: const Icon(Icons.chevron_left),
          onPressed: () => _move(-1),
        ),
        IconButton(
          tooltip: 'Later',
          icon: const Icon(Icons.chevron_right),
          onPressed: () => _move(1),
        ),
      ],
      children: [
        Choices<String>(
          options: const {'week': 'Week', 'month': 'Month', 'year': 'Year'},
          value: _mode,
          onSelected: (v) => setState(() => _mode = v!),
        ),
        if (_mode == 'week')
          for (var i = 0; i < 7; i++)
            () {
              final date = addDays(_week, i);
              final mine = planner.tasks().where(
                (t) => !t.closed && t.loose == null && t.planned == date,
              );
              return Panel(
                onTap: () =>
                    push(context, DayPlan(deps: widget.deps, day: date)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${shortDay(date, planner.day)} · '
                      '${minutes(planner.load(date))}',
                    ),
                    for (final t in mine) Text(t.title),
                  ],
                ),
              );
            }(),
        if (_mode == 'year')
          for (var m = 1; m <= 12; m++)
            Link(
              monthNames[m - 1],
              value:
                  '${planner.tasks().where((t) => !t.closed && t.planned?.year == _month.year && t.planned?.month == m).length}',
              onTap: () => setState(() {
                _month = DateTime(_month.year, m);
                _mode = 'month';
              }),
            ),
        if (_mode == 'month')
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 0.75,
            children: [
              for (var i = 0; i < 7; i++)
                Center(
                  child: Text(
                    weekdayNames[(_first - 1 + i) % 7].substring(0, 1),
                  ),
                ),
              for (var i = 0; i < blank; i++) const SizedBox(),
              for (var d = 1; d <= days; d++)
                () {
                  final date = DateTime(_month.year, _month.month, d);
                  final load = planner.load(date);
                  final isToday = date == planner.day;
                  return InkWell(
                    key: Key('day-${dayKey(date)}'),
                    onTap: () =>
                        push(context, DayPlan(deps: widget.deps, day: date)),
                    child: Container(
                      margin: const EdgeInsets.all(1),
                      decoration: BoxDecoration(
                        color: load == 0
                            ? null
                            : scheme.surfaceContainerHighest,
                        border: isToday
                            ? Border.all(color: scheme.primary, width: 2)
                            : null,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          children: [
                            Text('$d'),
                            if (load > 0)
                              Text(
                                minutes(load),
                                style: const TextStyle(fontSize: 10),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }(),
            ],
          ),
      ],
    );
  });
}

/// One day as hours. Long-press a block to move it, pull its handle to make
/// it longer. One pixel is one minute.
class DayPlan extends StatelessWidget {
  const DayPlan({super.key, required this.deps, required this.day});

  final Deps deps;
  final DateTime day;

  static const _first = 6 * 60, _last = 23 * 60;

  Future<void> _newEvent(BuildContext context) async {
    final title = await askText(context, 'Event');
    if (title == null || title.isEmpty || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 12, minute: 0),
    );
    if (time == null) return;
    deps.planner.addEvent(title, day, time.hour * 60 + time.minute, 60);
  }

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final mine = planner
        .tasks()
        .where((t) => !t.closed && t.loose == null && t.planned == day)
        .toList();
    final timed = mine.where((t) => t.at != null).toList()
      ..sort((a, b) => a.at!.compareTo(b.at!));
    final untimed = mine.where((t) => t.at == null).toList();
    final from = timed.isEmpty || timed.first.at! >= _first
        ? _first
        : timed.first.at! ~/ 60 * 60;
    final scheme = Theme.of(context).colorScheme;
    return Screen(
      title: shortDay(day, planner.day),
      actions: [
        IconButton(
          tooltip: 'Add event',
          icon: const Icon(Icons.event),
          onPressed: () => _newEvent(context),
        ),
      ],
      children: [
        Section('Time blocks', trailing: minutes(planner.load(day))),
        if (untimed.isNotEmpty) const Section('Any time'),
        for (final t in untimed)
          Row(
            children: [
              Expanded(child: TaskRow(deps, t)),
              IconButton(
                tooltip: 'Set a time for ${t.title}',
                icon: const Icon(Icons.schedule),
                onPressed: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: const TimeOfDay(hour: 9, minute: 0),
                  );
                  if (time != null) {
                    planner.update(t.id, {'at': time.hour * 60 + time.minute});
                  }
                },
              ),
            ],
          ),
        SizedBox(
          height: (_last - from).toDouble() + 20,
          child: Stack(
            children: [
              for (var m = from; m <= _last; m += 60)
                Positioned(
                  top: (m - from).toDouble(),
                  left: 0,
                  right: 0,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 46,
                        child: Text(
                          clockText(m),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                ),
              for (final t in timed)
                Positioned(
                  key: ValueKey(t.id),
                  top: (t.at! - from).toDouble() + 8,
                  left: 52,
                  right: 0,
                  height: (t.estimate ?? 30).clamp(30, 600).toDouble(),
                  child: _Block(deps: deps, task: t, color: scheme.primary),
                ),
            ],
          ),
        ),
      ],
    );
  });
}

class _Block extends StatefulWidget {
  const _Block({required this.deps, required this.task, required this.color});

  final Deps deps;
  final Task task;
  final Color color;

  @override
  State<_Block> createState() => _BlockState();
}

class _BlockState extends State<_Block> {
  double _moved = 0;
  double _grown = 0;

  int _snap(double minutes) => (minutes / 15).round() * 15;

  @override
  Widget build(BuildContext context) {
    final t = widget.task;
    final planner = widget.deps.planner;
    final on = Theme.of(context).colorScheme.onPrimary;
    return Transform.translate(
      offset: Offset(0, _moved),
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              key: Key('block-${t.title}'),
              onTap: () =>
                  push(context, TaskScreen(deps: widget.deps, id: t.id)),
              onLongPressStart: (_) => widget.deps.cues.play(Cue.pick),
              onLongPressMoveUpdate: (d) =>
                  setState(() => _moved = d.offsetFromOrigin.dy),
              onLongPressEnd: (_) {
                widget.deps.cues.play(Cue.drop);
                final at = (t.at! + _snap(_moved)).clamp(0, 23 * 60 + 45);
                setState(() => _moved = 0);
                planner.update(t.id, {'at': at}, 'Move block');
              },
              child: Container(
                alignment: Alignment.topLeft,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                clipBehavior: Clip.hardEdge,
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${clockText(t.at!)}  ${t.title}',
                  maxLines: 1,
                  style: TextStyle(color: on, fontSize: 12),
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: GestureDetector(
              key: Key('resize-${t.title}'),
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: (d) => setState(() => _grown += d.delta.dy),
              onVerticalDragEnd: (_) {
                final length = ((t.estimate ?? 30) + _snap(_grown)).clamp(
                  15,
                  600,
                );
                setState(() => _grown = 0);
                planner.update(t.id, {'estimate': length}, 'Resize block');
              },
              child: SizedBox(
                width: 48,
                height: 30,
                child: Icon(
                  Icons.drag_handle,
                  size: 18,
                  color: on,
                  semanticLabel: 'Resize ${t.title}',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
