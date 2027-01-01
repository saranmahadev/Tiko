import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../capture/add_sheet.dart';
import '../design/theme.dart';
import '../domain/day.dart';
import '../tasks/task_card.dart';
import '../ui/common.dart';
import '../ui/kit.dart';
import 'plan_day.dart';

/// Planning: a week read as one list, or a month to jump around in.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key, required this.deps});

  final Deps deps;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  bool _month = false;
  DateTime? _picked;
  late DateTime _shown = DateTime(
    deps.planner.today.year,
    deps.planner.today.month,
  );

  Deps get deps => widget.deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final today = planner.today;
    final picked = _picked ?? today;
    return TPage(
      title: _month ? monthNames[_shown.month - 1] : 'Plan',
      sub: _month ? '${_shown.year}' : monthNames[today.month - 1],
      actions: [
        if (!_month)
          Pill(
            'Plan my day',
            key: const Key('plan-day'),
            icon: Icons.auto_awesome_outlined,
            on: true,
            onTap: () => push(context, PlanDay(deps: deps)),
          ),
        RoundButton(
          _month ? Icons.view_agenda_outlined : Icons.calendar_month_outlined,
          _month ? 'Show week' : 'Show month',
          onTap: () => setState(() => _month = !_month),
        ),
      ],
      children: _month ? _monthView(picked) : _weekView(picked),
    );
  });

  List<Widget> _weekView(DateTime picked) {
    final planner = deps.planner;
    final today = planner.today;
    final days = [for (var i = 0; i < 7; i++) addDays(today, i)];
    // A tapped day moves to the top of the list.
    final from = days.indexOf(picked).clamp(0, 6);
    return [
      Row(
        children: [
          for (final (i, d) in days.indexed) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: _Day(
                d,
                key: Key('day-${dayKey(d)}'),
                on: d == picked,
                busy: planner.on(d).isNotEmpty,
                onTap: () => setState(() => _picked = d),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 8),
      for (final d in days.skip(from)) ..._section(d),
    ];
  }

  List<Widget> _section(DateTime d) {
    final planner = deps.planner;
    final tasks = planner.on(d);
    final name = switch (daysBetween(planner.today, d)) {
      0 => 'Today',
      1 => 'Tomorrow',
      _ => '${weekdayNames[d.weekday - 1]} ${d.day}',
    };
    return [
      Heading(
        name,
        trailing: tasks.isEmpty
            ? 'Free'
            : '${tasks.length} task${tasks.length == 1 ? '' : 's'}',
      ),
      for (final t in tasks) TaskCard(deps, t),
      if (tasks.isEmpty)
        Blank(
          'Add for ${name == 'Today' || name == 'Tomorrow' ? name.toLowerCase() : name}',
          onTap: () => showAddSheet(context, deps, day: d),
        ),
    ];
  }

  List<Widget> _monthView(DateTime picked) {
    final planner = deps.planner;
    final first = _shown;
    final lead = first.weekday - 1;
    final length = DateTime(first.year, first.month + 1, 0).day;
    final rows = ((lead + length) / 7).ceil();
    final counts = <DateTime, int>{};
    for (final t in planner.tasks()) {
      final w = t.date;
      if (w != null && t.parentId == null && !t.done) {
        counts[w] = (counts[w] ?? 0) + 1;
      }
    }
    void turn(int by) =>
        setState(() => _shown = DateTime(first.year, first.month + by));
    return [
      TCard(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: () => turn(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: () => turn(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Row(
              children: [
                for (final n in weekdayNames)
                  Expanded(
                    child: Text(
                      n[0],
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
            for (var w = 0; w < rows; w++)
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: () {
                        final n = w * 7 + i - lead + 1;
                        if (n < 1 || n > length) {
                          return const SizedBox(height: 48);
                        }
                        final d = DateTime(first.year, first.month, n);
                        return _Cell(
                          d,
                          key: Key('month-${dayKey(d)}'),
                          on: d == picked,
                          today: d == planner.today,
                          count: counts[d] ?? 0,
                          onTap: () => setState(() => _picked = d),
                        );
                      }(),
                    ),
                ],
              ),
          ],
        ),
      ),
      ..._section(picked),
      if (planner.on(picked).isNotEmpty)
        Blank(
          'Add to this day',
          onTap: () => showAddSheet(context, deps, day: picked),
        ),
    ];
  }
}

class _Day extends StatelessWidget {
  const _Day(
    this.day, {
    super.key,
    required this.on,
    required this.busy,
    required this.onTap,
  });

  final DateTime day;
  final bool on, busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fg = on ? s.onPrimary : s.onSurface;
    return Semantics(
      selected: on,
      button: true,
      label: '${weekdayNames[day.weekday - 1]} ${day.day}',
      excludeSemantics: true,
      child: Material(
        color: on ? s.primary : Tone.of(context).card,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 66),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  child: Text(
                    weekdayNames[day.weekday - 1][0],
                    style: text.bodySmall!.copyWith(color: fg),
                  ),
                ),
                FittedBox(
                  child: Text(
                    '${day.day}',
                    style: text.titleMedium!.copyWith(color: fg),
                  ),
                ),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: busy ? fg : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(
    this.day, {
    super.key,
    required this.on,
    required this.today,
    required this.count,
    required this.onTap,
  });

  final DateTime day;
  final bool on, today;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final fg = on ? s.onPrimary : s.onSurface;
    return Semantics(
      selected: on,
      button: true,
      label: '${day.day} ${monthNames[day.month - 1]}, $count tasks',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: on ? s.primary : null,
            borderRadius: BorderRadius.circular(14),
            border: today && !on ? Border.all(color: s.onSurface) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                child: Text(
                  '${day.day}',
                  style: Theme.of(context).textTheme.labelLarge!
                      .copyWith(color: fg),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < count.clamp(0, 3); i++)
                    Container(
                      width: 4,
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: fg,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
