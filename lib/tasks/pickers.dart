import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/day.dart';
import '../domain/repeat.dart';
import '../lists/list_icons.dart';
import '../ui/common.dart';
import '../ui/kit.dart';
import 'task_card.dart';

/// Answers are wrapped so that closing a sheet differs from choosing nothing.
typedef Picked<T> = ({T value});

/// The named days a task can move to.
List<(String, IconData, DateTime)> nearDays(DateTime today) => [
  ('Today', Icons.wb_sunny_outlined, today),
  ('Tomorrow', Icons.arrow_forward, addDays(today, 1)),
  ('This weekend', Icons.weekend_outlined, weekendOf(today)),
  ('Next week', Icons.calendar_today_outlined, nextWeekOf(today)),
];

DateTime weekendOf(DateTime d) => addDays(d, (6 - d.weekday) % 7);
DateTime nextWeekOf(DateTime d) => addDays(d, 8 - d.weekday);

/// A null value means someday.
Future<Picked<DateTime?>?> pickWhen(
  BuildContext context,
  DateTime today, {
  DateTime? current,
  bool someday = true,
  String title = 'Move to',
}) => openSheet<Picked<DateTime?>>(
  context,
  title,
  (sheet) => [
    for (final (label, icon, day) in nearDays(today))
      Option(
        label,
        icon: icon,
        sub: '${weekdayNames[day.weekday - 1]} ${day.day}',
        on: current == day,
        onTap: () => Navigator.pop(sheet, (value: day)),
      ),
    Option(
      'Pick a date',
      icon: Icons.calendar_month_outlined,
      onTap: () async {
        final day = await pickDay(sheet, current ?? today, first: today);
        if (day != null && sheet.mounted) {
          Navigator.pop(sheet, (value: day));
        }
      },
    ),
    if (someday)
      Option(
        'Someday',
        icon: Icons.hourglass_empty,
        onTap: () => Navigator.pop(sheet, (value: null)),
      ),
  ],
);

const reminderChoices = [
  ('Morning', Icons.wb_sunny_outlined, 9 * 60),
  ('Late morning', Icons.schedule, 10 * 60),
  ('Evening', Icons.nightlight_outlined, 18 * 60),
];

/// Minutes of the day; a null value means no reminder. Times already gone on
/// [day] are not offered.
Future<Picked<int?>?> pickReminder(
  BuildContext context,
  Deps deps,
  DateTime day, {
  int? current,
}) {
  bool ahead(int at) => DateTime(
    day.year,
    day.month,
    day.day,
    at ~/ 60,
    at % 60,
  ).isAfter(deps.planner.now);
  return openSheet<Picked<int?>>(
    context,
    'Remind me',
    (sheet) => [
      Option(
        'No reminder',
        icon: Icons.notifications_off_outlined,
        on: current == null,
        onTap: () => Navigator.pop(sheet, (value: null)),
      ),
      for (final (label, icon, at) in reminderChoices)
        if (ahead(at))
          Option(
            label,
            icon: icon,
            sub: clockText(at),
            on: current == at,
            onTap: () => Navigator.pop(sheet, (value: at)),
          ),
      Option(
        'Another time',
        icon: Icons.edit_outlined,
        onTap: () async {
          final time = await showTimePicker(
            context: sheet,
            initialTime: const TimeOfDay(hour: 12, minute: 0),
          );
          if (time == null || !sheet.mounted) return;
          final at = time.hour * 60 + time.minute;
          if (!ahead(at)) {
            Navigator.pop(sheet);
            say(context, 'That time has passed, so it would not ring.');
            return;
          }
          Navigator.pop(sheet, (value: at));
        },
      ),
    ],
  );
}

/// An empty value means no list.
Future<Picked<String?>?> pickList(
  BuildContext context,
  Deps deps, {
  String? current,
}) => openSheet<Picked<String?>>(
  context,
  'List',
  (sheet) => [
    Option(
      'Inbox',
      icon: Icons.inbox_outlined,
      on: current == null,
      onTap: () => Navigator.pop(sheet, (value: null)),
    ),
    for (final list in deps.planner.lists())
      Option(
        list.name,
        icon: listIcons[list.icon] ?? Icons.folder_outlined,
        on: current == list.id,
        onTap: () => Navigator.pop(sheet, (value: list.id)),
      ),
  ],
);

Future<Picked<int>?> pickPriority(BuildContext context, {int current = 0}) =>
    openSheet<Picked<int>>(
      context,
      'Priority',
      (sheet) => [
        for (final p in const [0, 1, 2, 3])
          Option(
            priorityNames[p]!,
            icon: p == 0 ? Icons.block : Icons.flag_outlined,
            on: current == p,
            onTap: () => Navigator.pop(sheet, (value: p)),
          ),
      ],
    );

/// A null value means it does not repeat.
Future<Picked<Repeat?>?> pickRepeat(
  BuildContext context,
  DateTime day, {
  Repeat? current,
}) {
  final simple = current?.every == 1;
  return openSheet<Picked<Repeat?>>(
    context,
    'Repeat',
    (sheet) => [
      Option(
        'Never',
        icon: Icons.block,
        on: current == null,
        onTap: () => Navigator.pop(sheet, (value: null)),
      ),
      for (final (label, icon, unit) in const [
        ('Every day', Icons.wb_sunny_outlined, RepeatUnit.day),
        ('Every week', Icons.repeat, RepeatUnit.week),
        ('Every month', Icons.calendar_today_outlined, RepeatUnit.month),
        ('Every year', Icons.flag_outlined, RepeatUnit.year),
      ])
        Option(
          label,
          icon: icon,
          sub: switch (unit) {
            RepeatUnit.week => weekdayNames[day.weekday - 1],
            RepeatUnit.month => 'Day ${day.day}',
            RepeatUnit.year => '${day.day} ${monthNames[day.month - 1]}',
            RepeatUnit.day => null,
          },
          on: simple && current!.unit == unit,
          onTap: () => Navigator.pop(sheet, (
            value: Repeat(unit: unit, anchorDay: day.day),
          )),
        ),
      Option(
        'Custom',
        icon: Icons.tune,
        sub: current != null && !simple ? current.label : null,
        on: current != null && !simple,
        onTap: () async {
          final custom = await showDialog<Repeat>(
            context: sheet,
            builder: (_) => _CustomRepeat(day),
          );
          if (custom != null && sheet.mounted) {
            Navigator.pop(sheet, (value: custom));
          }
        },
      ),
    ],
  );
}

class _CustomRepeat extends StatefulWidget {
  const _CustomRepeat(this.day);

  final DateTime day;

  @override
  State<_CustomRepeat> createState() => _CustomRepeatState();
}

class _CustomRepeatState extends State<_CustomRepeat> {
  int _every = 2;
  RepeatUnit _unit = RepeatUnit.day;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Repeat every'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Fewer',
              onPressed: _every > 1 ? () => setState(() => _every--) : null,
              icon: const Icon(Icons.remove),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '$_every',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            IconButton(
              tooltip: 'More',
              onPressed: _every < 99 ? () => setState(() => _every++) : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final (unit, label) in const [
              (RepeatUnit.day, 'days'),
              (RepeatUnit.week, 'weeks'),
              (RepeatUnit.month, 'months'),
            ])
              Pill(
                label,
                on: _unit == unit,
                onTap: () => setState(() => _unit = unit),
              ),
          ],
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(
          context,
          Repeat(unit: _unit, every: _every, anchorDay: widget.day.day),
        ),
        child: const Text('OK'),
      ),
    ],
  );
}
