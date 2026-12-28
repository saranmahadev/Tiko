import 'day.dart';
import 'task.dart';

/// Minutes assumed for a task with no estimate.
const defaultEstimate = 30;

/// Planned minutes, stretched by how far estimates usually miss.
int plannedMinutes(Iterable<Task> tasks, {double Function(Task)? factor}) =>
    tasks
        .fold(
          0.0,
          (sum, t) =>
              sum + (t.estimate ?? defaultEstimate) * (factor?.call(t) ?? 1),
        )
        .round();

/// Open tasks that fit, best first, each with the reasons it was picked.
List<(Task, List<String>)> suggest(
  Iterable<Task> tasks,
  DateTime today, {
  required int minutes,
  String energy = '',
  String place = '',
}) {
  final found = <(int, Task, List<String>)>[];
  for (final t in tasks) {
    final need = t.estimate ?? defaultEstimate;
    if (need > minutes) continue;
    if (energy == 'low' && t.energy == 'high') continue;
    if (place.isNotEmpty && t.place.isNotEmpty && t.place != place) continue;
    var score = 0;
    final why = <String>['fits in ${minutes}m'];
    if (t.deadline != null) {
      final away = daysBetween(today, t.deadline!);
      if (away <= 0) {
        score += 100;
        why.add(away == 0 ? 'due today' : 'overdue');
      } else if (away <= 3) {
        score += 50;
        why.add('due in $away days');
      }
    }
    if (t.planned == today) {
      score += 30;
      why.add('planned today');
    }
    if (t.priority > 0) {
      score += (5 - t.priority) * 10;
      if (t.priority <= 2) why.add('priority ${t.priority}');
    }
    if (place.isNotEmpty && t.place == place) {
      score += 20;
      why.add('you are at $place');
    }
    if (energy.isNotEmpty && t.energy == energy) {
      score += 15;
      why.add('matches your energy');
    }
    found.add((score, t, why));
  }
  found.sort((a, b) => b.$1.compareTo(a.$1));
  return [for (final (_, t, why) in found) (t, why)];
}
