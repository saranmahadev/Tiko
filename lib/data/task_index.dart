import '../domain/task.dart';
import 'store.dart';

/// The tasks, grouped the ways screens ask for them. Built once after each
/// change to tasks, so drawing a screen does not scan them all again.
class TaskIndex {
  TaskIndex(Iterable<Doc> docs) {
    for (final doc in docs) {
      final task = Task.of(doc);
      if (task.deleted) {
        trash.add(task);
        continue;
      }
      live.add(task);
      final parent = task.parentId;
      if (parent != null) {
        (_steps[parent] ??= []).add(task);
      } else if (!task.done) {
        final date = task.date;
        if (date != null) (_open[date] ??= []).add(task);
      }
    }
    trash.sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));
  }

  /// Not in the trash.
  final live = <Task>[];

  /// Most recently deleted first.
  final trash = <Task>[];

  final _steps = <String, List<Task>>{};
  final _open = <DateTime, List<Task>>{};

  List<Task> steps(String id) => _steps[id] ?? const [];

  /// Open tasks, not steps, for [date].
  List<Task> open(DateTime date) => _open[date] ?? const [];

  /// The days that have open tasks, in no particular order.
  Iterable<DateTime> get days => _open.keys;
}
