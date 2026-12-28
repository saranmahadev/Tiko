import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/day.dart';
import '../ui/common.dart';

/// A month with the planned time per day.
class Calendar extends StatefulWidget {
  const Calendar({super.key, required this.deps});

  final Deps deps;

  @override
  State<Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<Calendar> {
  late DateTime _month = DateTime(
    widget.deps.planner.day.year,
    widget.deps.planner.day.month,
  );

  void _move(int by) =>
      setState(() => _month = DateTime(_month.year, _month.month + by));

  @override
  Widget build(BuildContext context) => Watch(widget.deps, (context) {
    final planner = widget.deps.planner;
    final scheme = Theme.of(context).colorScheme;
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final blank = _month.weekday - 1;
    return Screen(
      title: '${monthNames[_month.month - 1]} ${_month.year}',
      actions: [
        IconButton(
          tooltip: 'Previous month',
          icon: const Icon(Icons.chevron_left),
          onPressed: () => _move(-1),
        ),
        IconButton(
          tooltip: 'Next month',
          icon: const Icon(Icons.chevron_right),
          onPressed: () => _move(1),
        ),
      ],
      children: [
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.75,
          children: [
            for (final w in weekdayNames)
              Center(child: Text(w.substring(0, 1))),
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
                      color: load == 0 ? null : scheme.surfaceContainerHighest,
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

/// One day as time blocks, with what has no time below.
class DayPlan extends StatelessWidget {
  const DayPlan({super.key, required this.deps, required this.day});

  final Deps deps;
  final DateTime day;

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
    return Screen(
      title: shortDay(day, planner.day),
      children: [
        Section('Time blocks', trailing: minutes(planner.load(day))),
        for (final t in timed)
          Panel(
            child: Row(
              children: [
                Text(clockText(t.at!)),
                const SizedBox(width: 12),
                Expanded(child: TaskRow(deps, t)),
                IconButton(
                  tooltip: 'Remove time',
                  icon: const Icon(Icons.close),
                  onPressed: () => planner.update(t.id, {'at': null}),
                ),
              ],
            ),
          ),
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
        if (mine.isEmpty) const Empty('Nothing planned.'),
      ],
    );
  });
}
