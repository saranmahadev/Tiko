import '../data/planner.dart';
import 'day.dart';
import 'task.dart';

/// How much longer tasks take than estimated: the median of at least five
/// finished, timed tasks, kept between a half and three.
double estimateFactorOf(Iterable<Task> tasks) {
  final ratios = [
    for (final t in tasks)
      if (t.done && (t.estimate ?? 0) > 0 && t.spent > 0) t.spent / t.estimate!,
  ]..sort();
  if (ratios.length < 5) return 1;
  final mid = ratios.length ~/ 2;
  final median = ratios.length.isOdd
      ? ratios[mid]
      : (ratios[mid - 1] + ratios[mid]) / 2;
  return median.clamp(0.5, 3).toDouble();
}

/// Tasks added and finished per week, oldest first.
List<({int added, int done})> weekly(
  Iterable<Task> tasks,
  DateTime today, {
  int weeks = 8,
}) {
  final added = List.filled(weeks, 0), done = List.filled(weeks, 0);
  final start = addDays(today, 1 - today.weekday - 7 * (weeks - 1));
  void count(List<int> into, DateTime? at) {
    if (at == null) return;
    final days = daysBetween(start, at);
    if (days >= 0 && days < weeks * 7) into[days ~/ 7]++;
  }

  for (final t in tasks) {
    count(added, t.createdAt);
    if (t.done) count(done, t.completedAt);
  }
  return [for (var i = 0; i < weeks; i++) (added: added[i], done: done[i])];
}

/// Focus minutes per project, most first.
List<(String, int)> timeByProject(Planner p) {
  final totals = <String, int>{};
  for (final t in p.tasks().where((t) => t.spent > 0)) {
    final name = p.project(t.projectId)?.name ?? 'Inbox';
    totals[name] = (totals[name] ?? 0) + t.spent;
  }
  return [for (final e in totals.entries) (e.key, e.value)]
    ..sort((a, b) => b.$2.compareTo(a.$2));
}

/// (hour, tasks finished), busiest first.
List<(int, int)> bestHours(Iterable<Task> tasks) {
  final hours = <int, int>{};
  for (final t in tasks) {
    if (t.done && t.completedAt != null) {
      final h = t.completedAt!.hour;
      hours[h] = (hours[h] ?? 0) + 1;
    }
  }
  return [for (final e in hours.entries) (e.key, e.value)]
    ..sort((a, b) => b.$2.compareTo(a.$2));
}

const _noise = {'a', 'an', 'the', 'to', 'and', 'of', 'for', 'my', 'on', 'in'};

Set<String> _words(String s) => {
  for (final w in s.toLowerCase().split(
    RegExp(r'[^\p{L}\p{N}]+', unicode: true),
  ))
    if (w.isNotEmpty && !_noise.contains(w)) w,
};

double _alike(Set<String> a, Set<String> b) =>
    a.isEmpty || b.isEmpty ? 0 : a.intersection(b).length / a.union(b).length;

/// An open task that says nearly the same thing.
Task? duplicateOf(Iterable<Task> tasks, String title) {
  final words = _words(title);
  for (final t in tasks) {
    if (!t.closed && _alike(words, _words(t.title)) >= 0.8) return t;
  }
  return null;
}

typedef Suggestion = ({String? projectId, List<String> tags, int? estimate});

/// The fields of the most similar past task, if one is similar enough.
Suggestion? suggestFields(Iterable<Task> tasks, String title) {
  final words = _words(title);
  Task? best;
  var score = 0.3;
  for (final t in tasks) {
    if (t.projectId == null && t.tags.isEmpty && t.estimate == null) continue;
    final s = _alike(words, _words(t.title));
    if (s >= score) {
      best = t;
      score = s;
    }
  }
  if (best == null) return null;
  return (projectId: best.projectId, tags: best.tags, estimate: best.estimate);
}

/// Steps of the most similar task that had some.
List<String> suggestSteps(Iterable<Task> tasks, Task task) {
  final words = _words(task.title);
  final all = tasks.toList();
  var best = <String>[];
  var score = 0.4;
  for (final t in all) {
    if (t.id == task.id) continue;
    final s = _alike(words, _words(t.title));
    if (s < score) continue;
    final steps = [
      for (final k in all)
        if (k.parentId == t.id) k.title,
    ];
    if (steps.isNotEmpty) {
      best = steps;
      score = s;
    }
  }
  return best;
}

/// The factor learnt from the same project, else the same first tag, else
/// everything.
double factorOf(Task task, List<Task> all) {
  bool timed(Task t) => t.done && (t.estimate ?? 0) > 0 && t.spent > 0;
  for (final same in <bool Function(Task)>[
    if (task.projectId != null) (t) => t.projectId == task.projectId,
    if (task.tags.isNotEmpty) (t) => t.tags.contains(task.tags.first),
  ]) {
    final group = all.where((t) => timed(t) && same(t)).toList();
    if (group.length >= 5) return estimateFactorOf(group);
  }
  return estimateFactorOf(all);
}

/// Focus minutes per area, most first.
List<(String, int)> timeByArea(Planner p) {
  final totals = <String, int>{};
  for (final t in p.tasks().where((t) => t.spent > 0)) {
    final area = p.project(t.projectId)?.area ?? 'No area';
    totals[area] = (totals[area] ?? 0) + t.spent;
  }
  return [for (final e in totals.entries) (e.key, e.value)]
    ..sort((a, b) => b.$2.compareTo(a.$2));
}

/// A quiet line for a moment worth marking, if any.
String? rewardFor(Planner p) {
  final done = p.tasks().where((t) => t.done).length;
  if (const {10, 50, 100, 500, 1000, 5000}.contains(done)) {
    return 'That is $done tasks finished.';
  }
  final left = [...p.today(evening: false), ...p.today(evening: true)];
  if (left.every((t) => t.event) && p.doneOn(p.day).isNotEmpty) {
    return 'Today is clear. Well done.';
  }
  return null;
}
