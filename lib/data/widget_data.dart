import '../domain/day.dart';
import '../domain/task.dart';
import 'planner.dart';

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Rows a widget may scroll through.
const _rows = 50;

/// Everything the home screen widgets show. With [locked] it holds counts
/// only, since the home screen is outside the app lock.
Map<String, Object?> widgetData(Planner planner, {required bool locked}) {
  final today = planner.today;

  Map<String, Object?> row(Task t, {bool listName = true}) => {
    'id': t.id,
    'on': t.date == null ? '' : dayKey(t.date!),
    'title': t.title,
    'meta': t.remindAt != null
        ? clockText(t.remindAt!)
        : (listName ? planner.list(t.listId)?.name : null) ?? '',
    'done': t.done,
  };

  int order(Task a, Task b) {
    // Timed tasks by time, then by priority with none last.
    final time = (a.remindAt ?? 1440).compareTo(b.remindAt ?? 1440);
    if (time != 0) return time;
    int rank(Task t) => t.priority == 0 ? 4 : t.priority;
    return rank(a).compareTo(rank(b));
  }

  final open = planner.dueToday()..sort(order);
  final done = planner.doneOn(today).where((t) => t.parentId == null).toList();
  final overdue = planner.overdue();

  Map<String, Object?> list(String id, String name, List<Task> tasks) {
    final left = tasks.where((t) => !t.done).toList()..sort(order);
    final finished = tasks.where((t) => t.done).toList();
    return {
      'id': id,
      'name': name,
      'done': finished.length,
      'total': tasks.length,
      'tasks': [
        for (final t in [...left, ...finished].take(_rows))
          row(t, listName: false),
      ],
    };
  }

  return {
    'locked': locked,
    'date': dayKey(today),
    'day': '${today.day}',
    'weekday': _weekdays[today.weekday - 1],
    'today': {
      'done': done.length,
      'total': open.length + done.length,
      'tasks': locked
          ? const <Object>[]
          : [
              for (final t in [...open, ...done].take(_rows)) row(t),
            ],
    },
    'next': locked || open.isEmpty ? null : row(open.first),
    'overdue': {
      'count': overdue.length,
      'oldest': overdue.isEmpty ? '' : shortDay(overdue.first.date!, today),
    },
    'week': [
      for (var i = 0; i < 7; i++)
        () {
          final d = addDays(today, i);
          return {
            'letter': _weekdays[d.weekday - 1][0],
            'day': '${d.day}',
            'count': planner.on(d).length,
          };
        }(),
    ],
    'lists': locked
        ? const <Object>[]
        : [
            list('', 'Inbox', planner.inbox()),
            for (final l in planner.lists())
              list(l.id, l.name, planner.inList(l.id)),
          ],
  };
}
