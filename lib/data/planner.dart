import 'dart:typed_data';

import '../domain/day.dart';
import '../domain/outline.dart';
import '../domain/query.dart';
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
        // Move every date by the same amount as the task's own date.
        final shift = daysBetween(t.planned ?? t.deadline ?? day, next);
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
            if (!repeat.fromCompletion)
              'anchorDay': repeat.anchorDay ?? anchor.day,
            if (repeat.left != null) 'left': repeat.left! - 1,
          },
        }, 'Complete task');
        for (final kid in subtasks(id)) {
          update(kid.id, {'status': 'open', 'completedAt': null});
        }
      });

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

  List<Project> archived() =>
      store.all('project').map(Project.new).where((p) => p.archived).toList();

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
      sorted(tasks().where((t) => t.projectId == id && t.parentId == null));

  List<Task> sorted(Iterable<Task> tasks) =>
      tasks.toList()..sort((a, b) => a.order.compareTo(b.order));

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

  /// Held back only by Someday or a start date still to come.
  bool available(Task t) =>
      !t.closed && !t.someday && !(t.start?.isAfter(day) ?? false);

  /// Open tasks planned for today, or due today and not put off.
  List<Task> today() => sorted(
    tasks().where(
      (t) =>
          t.parentId == null &&
          available(t) &&
          (t.when == day ||
              (t.deadline == day && (t.planned?.isBefore(day) ?? true))),
    ),
  );

  /// Open tasks whose day has gone, oldest first.
  List<Task> overdue() =>
      tasks()
          .where(
            (t) =>
                t.parentId == null &&
                available(t) &&
                t.deadline != day &&
                (t.when?.isBefore(day) ?? false),
          )
          .toList()
        ..sort((a, b) => a.when!.compareTo(b.when!));

  /// Open tasks on [d].
  List<Task> on(DateTime d) => d == day
      ? today()
      : sorted(
          tasks().where(
            (t) => t.parentId == null && available(t) && t.when == d,
          ),
        );

  /// Puts a task on [d], or in Someday when null.
  void move(String id, DateTime? d) => update(
    id,
    d == null
        ? {'someday': true, 'planned': null, 'deadline': null}
        : {'planned': dayKey(d), 'loose': null, 'someday': null},
    d == null ? 'Park' : 'Plan',
  );

  List<Task> doneOn(DateTime d) => tasks()
      .where(
        (t) => t.done && t.completedAt != null && dayOf(t.completedAt!) == d,
      )
      .toList();

  List<Task> someday() => tasks().where((t) => !t.closed && t.someday).toList();

  List<Task> search(String query) =>
      tasks().where((t) => queryMatches(t, query, day)).toList();

  /// The list goes; what was in it moves to Inbox.
  void deleteProject(String id) => store.change('Delete list', () {
    for (final t in tasks().where((t) => t.projectId == id)) {
      update(t.id, {'projectId': null}, 'Delete list');
    }
    store.remove('project', id);
  });

  List<Task> trash() =>
      store.all('task').map(Task.new).where((t) => t.deletedAt != null).toList()
        ..sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));

  void recover(String id) => store.change('Recover task', () {
    update(id, {'deletedAt': null}, 'Recover task');
    final t = task(id)!;
    for (final kid in trash().where((k) => k.parentId == id)) {
      recover(kid.id);
    }
    if (t.parentId != null && task(t.parentId!)?.deletedAt != null) {
      update(id, {'parentId': null});
    }
  });

  /// Removes for good what has been in the trash for 30 days.
  void emptyOldTrash({bool all = false}) => store.change('Empty trash', () {
    for (final t in trash()) {
      if (!all && daysBetween(t.deletedAt!, now) < 30) continue;
      for (final h in history(t.id)) {
        store.remove('history', h['id'] as String);
      }
      for (final (id, _, _) in attachments(t.id)) {
        store.remove('file', id);
      }
      store.remove('task', t.id);
    }
  });

  /// Finished tasks, newest day first.
  List<(DateTime, List<Task>)> log() {
    final days = <DateTime, List<Task>>{};
    for (final t in tasks().where((t) => t.done && t.completedAt != null)) {
      (days[dayOf(t.completedAt!)] ??= []).add(t);
    }
    return [
      for (final d in days.keys.toList()..sort((a, b) => b.compareTo(a)))
        (d, days[d]!),
    ];
  }

  static const maxAttachment = 10 * 1024 * 1024;

  String attach(String taskId, String name, Uint8List data) {
    if (data.length > maxAttachment) {
      throw ArgumentError('Attachments can be up to 10 MB.');
    }
    final id = store.newId();
    store.change('Attach file', () {
      store.db.putBlob(id, data);
      store.put('file', {
        'id': id,
        'taskId': taskId,
        'name': name,
        'size': data.length,
      });
    });
    return id;
  }

  /// (id, name, size).
  List<(String, String, int)> attachments(String taskId) => [
    for (final f in store.all('file'))
      if (f['taskId'] == taskId)
        (f['id'] as String, f['name'] as String, f['size'] as int),
  ];

  /// Bytes nothing refers to any more. Run at start, when undo is empty.
  void dropOrphans() {
    for (final id in store.db.blobIds()) {
      if (store.get('file', id) == null) store.db.removeBlob(id);
    }
  }
}
