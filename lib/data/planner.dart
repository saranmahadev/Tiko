import '../domain/day.dart';
import '../domain/outline.dart';
import '../domain/task.dart';
import 'store.dart';

/// Everything that can be done to tasks and projects.
class Planner {
  Planner(this.store);

  final Store store;

  DateTime get now => store.clock();
  DateTime get day => dayOf(now);
  int get _ms => now.millisecondsSinceEpoch;

  /// Tasks not in the trash.
  Iterable<Task> tasks() =>
      store.all('task').map(Task.new).where((t) => t.deletedAt == null);

  Task? task(String id) {
    final doc = store.get('task', id);
    return doc == null ? null : Task(doc);
  }

  Task add(String title, [Map<String, dynamic> fields = const {}]) {
    final doc = <String, dynamic>{
      'id': store.newId(),
      'title': title.trim(),
      'createdAt': _ms,
      'updatedAt': _ms,
      ...fields,
    }..removeWhere((_, v) => v == null);
    store.change('Add task', () => store.put('task', doc));
    return Task(doc);
  }

  /// Sets [changes]; a null value clears the field.
  Task update(String id, Map<String, dynamic> changes, [String? label]) {
    final old = task(id)!;
    final doc = <String, dynamic>{...old.doc, ...changes, 'updatedAt': _ms};
    final moved = parseDay(changes['planned']);
    if (moved != null && old.planned != null && moved.isAfter(old.planned!)) {
      doc['postponed'] = old.postponed + 1;
    }
    doc.removeWhere((_, v) => v == null);
    store.change(label ?? 'Edit task', () {
      store.put('task', doc);
      _remember(old, label ?? 'Edited');
    });
    return Task(doc);
  }

  void _remember(Task before, String label) {
    final doc = {
      'id': store.newId(),
      'taskId': before.id,
      'at': _ms,
      'label': label,
      'before': before.doc,
    };
    store.put('history', doc);
    final mine = history(before.id);
    for (final extra in mine.skip(30)) {
      store.remove('history', extra['id'] as String);
    }
  }

  /// Newest first.
  List<Doc> history(String taskId) =>
      store.all('history').where((h) => h['taskId'] == taskId).toList()
        ..sort((a, b) => (b['at'] as int).compareTo(a['at'] as int));

  void restore(Doc entry) => store.change('Restore', () {
    final before = Map<String, dynamic>.from(entry['before'] as Map);
    final current = task(before['id'] as String);
    store.put('task', before);
    if (current != null) _remember(current, 'Restored');
  });

  List<Task> subtasks(String id) =>
      tasks().where((t) => t.parentId == id).toList();

  (int, int) progress(String id) {
    final kids = subtasks(id);
    return (kids.where((t) => t.done).length, kids.length);
  }

  /// Finishes a task and its subtasks. A repeating task moves to its next
  /// date and leaves a done copy behind.
  void complete(String id, {bool done = true}) =>
      store.change(done ? 'Complete task' : 'Reopen task', () {
        final t = task(id)!;
        if (!done) {
          update(id, {'status': 'open', 'completedAt': null}, 'Reopen task');
          return;
        }
        final repeat = t.repeat;
        final anchor = repeat?.fromCompletion ?? false
            ? day
            : (t.planned ?? t.deadline ?? day);
        final next = repeat?.next(anchor);
        if (next == null) {
          for (final kid in subtasks(id).where((k) => !k.closed)) {
            complete(kid.id);
          }
          update(id, {'status': 'done', 'completedAt': _ms}, 'Complete task');
          return;
        }
        add(t.title, {
          ...t.doc,
          'id': store.newId(),
          'status': 'done',
          'completedAt': _ms,
          'repeat': null,
          'seriesId': id,
        });
        final shift = daysBetween(anchor, next);
        String? moved(DateTime? d) =>
            d == null ? null : dayKey(addDays(d, shift));
        update(id, {
          'planned': moved(t.planned),
          'deadline': moved(t.deadline),
          'start': moved(t.start),
          if (t.planned == null && t.deadline == null) 'planned': dayKey(next),
          'spent': null,
          'postponed': null,
          'repeat': {
            ...repeat!.toDoc(),
            'anchorDay': repeat.anchorDay ?? anchor.day,
            if (repeat.left != null) 'left': repeat.left! - 1,
          },
        }, 'Complete task');
        for (final kid in subtasks(id)) {
          update(kid.id, {'status': 'open', 'completedAt': null});
        }
      });

  /// Moves a repeating task on without doing it.
  void skip(String id) {
    final t = task(id)!;
    final from = t.planned ?? t.deadline ?? day;
    final next = t.repeat?.next(from);
    if (next == null) return;
    final key = t.planned == null && t.deadline != null
        ? 'deadline'
        : 'planned';
    update(id, {key: dayKey(next), 'postponed': null}, 'Skip once');
  }

  /// To the trash, with its subtasks.
  void delete(String id) => store.change('Delete task', () {
    for (final kid in subtasks(id)) {
      delete(kid.id);
    }
    update(id, {'deletedAt': _ms}, 'Delete task');
  });

  void addOutline(String text, [Map<String, dynamic> fields = const {}]) =>
      store.change('Add tasks', () {
        String? parent;
        for (final line in parseOutline(text)) {
          final t = add(line.title, {
            ...fields,
            if (line.child) 'parentId': parent,
          });
          if (!line.child) parent = t.id;
        }
      });

  Iterable<Project> projects() =>
      store.all('project').map(Project.new).where((p) => !p.archived);

  Project? project(String? id) {
    final doc = id == null ? null : store.get('project', id);
    return doc == null ? null : Project(doc);
  }

  Project addProject(
    String name, {
    String area = 'Personal',
    Map<String, dynamic> fields = const {},
  }) {
    final doc = <String, dynamic>{
      'id': store.newId(),
      'name': name.trim(),
      'area': area,
      'createdAt': _ms,
      ...fields,
    };
    store.change('Add project', () => store.put('project', doc));
    return Project(doc);
  }

  void updateProject(String id, Map<String, dynamic> changes) => store.change(
    'Edit project',
    () => store.put('project', {...store.get('project', id)!, ...changes}),
  );

  List<Task> inProject(String id) =>
      tasks().where((t) => t.projectId == id && t.parentId == null).toList();

  List<Task> inbox() => tasks()
      .where(
        (t) =>
            !t.closed &&
            !t.someday &&
            t.parentId == null &&
            t.projectId == null &&
            t.planned == null &&
            t.deadline == null,
      )
      .toList();

  /// Held back: a future start, someday, an open blocker, or not the next
  /// action of a sequential project.
  bool available(Task t) {
    if (t.closed || t.someday) return false;
    if (t.start?.isAfter(day) ?? false) return false;
    if (t.blockedBy.any((id) => task(id)?.closed == false)) return false;
    final p = project(t.projectId);
    if (p == null || !p.sequential || t.parentId != null) return true;
    final next = inProject(p.id).where((x) => !x.closed).firstOrNull;
    return next?.id == t.id;
  }

  /// Planned for today, or due today or earlier.
  List<Task> today({required bool evening}) => tasks()
      .where(
        (t) =>
            available(t) &&
            t.evening == evening &&
            t.loose == null &&
            (t.planned == day ||
                (t.deadline != null && !t.deadline!.isAfter(day))),
      )
      .toList();

  List<Task> doneOn(DateTime d) => tasks()
      .where(
        (t) => t.done && t.completedAt != null && dayOf(t.completedAt!) == d,
      )
      .toList();
}
