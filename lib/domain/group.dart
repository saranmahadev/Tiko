import '../data/planner.dart';
import 'day.dart';
import 'task.dart';

const groupings = {
  'project': 'Project',
  'date': 'Date',
  'priority': 'Priority',
  'tag': 'Tag',
  'status': 'Status',
};

const sortings = {
  'title': 'Title',
  'deadline': 'Deadline',
  'created': 'Created',
  'mine': 'My order',
};

/// (heading, tasks), headings in reading order.
List<(String, List<Task>)> grouped(
  Iterable<Task> tasks,
  String by,
  String sort,
  Planner p,
) {
  int compare(Task a, Task b) => switch (sort) {
    'title' => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    'deadline' => (a.deadline ?? DateTime(9999)).compareTo(
      b.deadline ?? DateTime(9999),
    ),
    'created' => (a.doc['createdAt'] as int).compareTo(
      b.doc['createdAt'] as int,
    ),
    _ => a.order.compareTo(b.order),
  };
  final groups = <String, List<Task>>{};
  final rank = <String, String>{};
  for (final t in [...tasks]..sort(compare)) {
    final (heading, key) = switch (by) {
      'date' =>
        t.planned == null
            ? ('No date', '9')
            : (shortDay(t.planned!, p.day), dayKey(t.planned!)),
      'priority' =>
        t.priority == 0
            ? ('No priority', '9')
            : ('Priority ${t.priority}', '${t.priority}'),
      'tag' =>
        t.tags.isEmpty ? ('No tag', '~') : ('#${t.tags.first}', t.tags.first),
      'status' => (t.status, t.status),
      _ => () {
        final name = p.project(t.projectId)?.name;
        return name == null ? ('Inbox', '~') : (name, name);
      }(),
    };
    (groups[heading] ??= []).add(t);
    rank[heading] = key;
  }
  final headings = groups.keys.toList()
    ..sort((a, b) => rank[a]!.compareTo(rank[b]!));
  return [for (final h in headings) (h, groups[h]!)];
}
