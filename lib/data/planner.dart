import 'dart:typed_data';

import '../domain/day.dart';
import '../domain/edit.dart';
import '../domain/repeat.dart';
import '../domain/search.dart';
import '../domain/task.dart';
import 'store.dart';
import 'task_index.dart';

/// A file kept with a task.
typedef Attachment = ({String id, String name, int size});

/// Everything that can be done to tasks and lists.
class Planner {
  Planner(this.store);

  final Store store;

  DateTime get now => store.clock();
  DateTime get today => dayOf(now);
  int get _ms => now.millisecondsSinceEpoch;

  TaskIndex get _index => store.derived('task', TaskIndex.new);

  /// Tasks not in the trash.
  Iterable<Task> tasks() => _index.live;

  Task? task(String id) {
    final doc = store.get('task', id);
    return doc == null ? null : Task.of(doc);
  }

  Task add(
    String title, {
    DateTime? date,
    String? listId,
    String? parentId,
    int priority = 0,
    int? remindAt,
    Repeat? repeat,
    String notes = '',
    bool someday = false,
    bool done = false,
    bool sample = false,
  }) {
    final doc = <String, dynamic>{
      'id': store.newId(),
      'title': title.trim(),
      'createdAt': _ms,
      if (date != null) 'date': dayKey(date),
      'listId': ?listId,
      'parentId': ?parentId,
      if (priority > 0) 'priority': priority,
      'remindAt': ?remindAt,
      if (repeat != null) 'repeat': repeat.toDoc(),
      if (notes.isNotEmpty) 'notes': notes,
      if (someday) 'someday': true,
      if (done) 'completedAt': _ms,
      if (sample) 'sample': true,
    };
    store.change(Edit.addTask, () => store.put('task', doc));
    return Task(doc);
  }

  /// Sets [changes] on a task; a null value clears the field.
  void _set(
    String id,
    Map<String, Object?> changes, [
    Edit edit = Edit.change,
  ]) {
    final doc = <String, dynamic>{...?store.get('task', id), ...changes}
      ..removeWhere((_, v) => v == null);
    if (doc['id'] == null) return;
    store.change(edit, () => store.put('task', doc));
  }

  /// An empty title is ignored.
  void rename(String id, String title) {
    if (title.trim().isNotEmpty) _set(id, {'title': title.trim()});
  }

  void setNotes(String id, String notes) =>
      _set(id, {'notes': notes.isEmpty ? null : notes});

  void setPriority(String id, int priority) =>
      _set(id, {'priority': priority == 0 ? null : priority});

  /// A reminder needs a day to ring on, so an undated task gets today.
  void setReminder(String id, int? minute) {
    final t = task(id);
    if (t == null) return;
    _set(id, {
      'remindAt': minute,
      if (minute != null && t.date == null) 'date': dayKey(today),
      if (minute != null) 'someday': null,
    });
  }

  /// A repeating task needs a day to count from.
  void setRepeat(String id, Repeat? repeat) {
    final t = task(id);
    if (t == null) return;
    _set(id, {
      'repeat': repeat?.toDoc(),
      if (repeat != null && t.date == null) 'date': dayKey(today),
      if (repeat != null) 'someday': null,
    });
  }

  // Actions on several tasks read the index once, before writing anything,
  // so their cost does not grow with the number of tasks squared.

  /// Puts a task on [date], or in Someday when null.
  void move(String id, DateTime? date) => moveAll([id], date);

  void moveAll(Iterable<String> ids, DateTime? date) =>
      store.change(date == null ? Edit.park : Edit.move, () {
        for (final id in ids) {
          _set(
            id,
            date == null
                ? {'someday': true, 'date': null}
                : {'date': dayKey(date), 'someday': null},
          );
        }
      });

  /// Puts a task and its steps in a list, or in the Inbox when null.
  void file(String id, String? listId) => fileAll([id], listId);

  void fileAll(Iterable<String> ids, String? listId) {
    final index = _index;
    store.change(Edit.change, () {
      for (final id in ids) {
        _set(id, {'listId': listId});
        for (final step in index.steps(id)) {
          _set(step.id, {'listId': listId});
        }
      }
    });
  }

  List<Task> steps(String id) => [..._index.steps(id)];

  (int, int) progress(String id) {
    final all = _index.steps(id);
    return (all.where((t) => t.done).length, all.length);
  }

  void reopen(String id) => _set(id, {'completedAt': null}, Edit.reopen);

  /// Finishes a task and its steps. A repeating task moves to its next date
  /// and leaves a finished copy behind.
  void complete(String id) => completeAll([id]);

  void completeAll(Iterable<String> ids) {
    final index = _index;
    store.change(Edit.complete, () {
      for (final id in ids) {
        _complete(id, index);
      }
    });
  }

  void _complete(String id, TaskIndex index) {
    final t = task(id);
    if (t == null || t.done) return;
    final repeat = t.repeat;
    if (repeat == null) {
      for (final step in index.steps(id)) {
        _complete(step.id, index);
      }
      _set(id, {'completedAt': _ms});
      return;
    }
    store.put(
      'task',
      {...t.doc, 'id': store.newId(), 'completedAt': _ms}..remove('repeat'),
    );
    final from = t.date ?? today;
    final anchored = Repeat(
      unit: repeat.unit,
      every: repeat.every,
      anchorDay: repeat.anchorDay ?? from.day,
    );
    // Days that have gone by are not owed.
    var next = anchored.next(from);
    while (!next.isAfter(today)) {
      next = anchored.next(next);
    }
    _set(id, {'date': dayKey(next), 'repeat': anchored.toDoc()});
    for (final step in index.steps(id)) {
      _set(step.id, {'completedAt': null});
    }
  }

  /// To the trash, with its steps.
  void delete(String id) => deleteAll([id]);

  void deleteAll(Iterable<String> ids) {
    final index = _index;
    void bin(String id) {
      for (final step in index.steps(id)) {
        bin(step.id);
      }
      _set(id, {'deletedAt': _ms});
    }

    store.change(Edit.delete, () => ids.forEach(bin));
  }

  List<Task> trash() => [..._index.trash];

  void recover(String id) {
    final binned = _index.trash;
    void restore(String id) {
      _set(id, {'deletedAt': null});
      for (final step in binned.where((t) => t.parentId == id)) {
        restore(step.id);
      }
    }

    store.change(Edit.recover, () {
      restore(id);
      // A step whose task is still in the trash stands on its own.
      final parent = task(id)?.parentId;
      if (parent != null && (task(parent)?.deleted ?? true)) {
        _set(id, {'parentId': null});
      }
    });
  }

  /// Removes for good what has been in the trash for 30 days.
  void emptyTrash({bool all = false}) {
    final binned = _index.trash;
    store.change(Edit.emptyTrash, () {
      for (final t in binned) {
        if (!all && daysBetween(t.deletedAt!, now) < 30) continue;
        for (final file in attachments(t.id)) {
          store.remove('file', file.id);
        }
        store.remove('task', t.id);
      }
    });
  }

  List<TaskList> lists() => store.all('list').map(TaskList.new).toList();

  TaskList? list(String? id) {
    final doc = id == null ? null : store.get('list', id);
    return doc == null ? null : TaskList(doc);
  }

  TaskList addList(String name, {String icon = 'folder'}) {
    final doc = <String, dynamic>{
      'id': store.newId(),
      'name': name.trim(),
      'icon': icon,
    };
    store.change(Edit.addList, () => store.put('list', doc));
    return TaskList(doc);
  }

  void renameList(String id, String name) {
    final doc = store.get('list', id);
    if (doc == null || name.trim().isEmpty) return;
    store.change(
      Edit.change,
      () => store.put('list', {...doc, 'name': name.trim()}),
    );
  }

  /// The list goes; what was in it moves to Inbox.
  void deleteList(String id) => store.change(Edit.deleteList, () {
    for (final t in tasks().where((t) => t.listId == id)) {
      _set(t.id, {'listId': null});
    }
    store.remove('list', id);
  });

  List<Task> inList(String id) =>
      tasks().where((t) => t.listId == id && t.parentId == null).toList();

  List<Task> inbox() => tasks()
      .where(
        (t) =>
            !t.done &&
            !t.someday &&
            t.parentId == null &&
            t.listId == null &&
            t.date == null,
      )
      .toList();

  List<Task> someday() => tasks().where((t) => !t.done && t.someday).toList();

  /// Open tasks, not steps, that are for [date].
  List<Task> on(DateTime date) => [..._index.open(date)];

  List<Task> dueToday() => on(today);

  /// Open tasks whose day has gone, oldest first.
  List<Task> overdue() {
    final index = _index;
    final gone = index.days.where((d) => d.isBefore(today)).toList()..sort();
    return [for (final day in gone) ...index.open(day)];
  }

  List<Task> doneOn(DateTime date) =>
      tasks().where((t) => t.done && dayOf(t.completedAt!) == date).toList();

  /// Finished tasks, newest day first.
  List<(DateTime, List<Task>)> log() {
    final days = <DateTime, List<Task>>{};
    for (final t in tasks().where((t) => t.done)) {
      (days[dayOf(t.completedAt!)] ??= []).add(t);
    }
    return [
      for (final d in days.keys.toList()..sort((a, b) => b.compareTo(a)))
        (d, days[d]!),
    ];
  }

  List<Task> search(String words, [Set<SearchFilter> filters = const {}]) =>
      tasks().where((t) => matches(t, words, filters)).toList();

  static const maxAttachment = 10 * 1024 * 1024;

  /// All attachments together, so that a backup stays small enough to open.
  static const maxAttached = 50 * 1024 * 1024;

  bool roomFor(int bytes) =>
      store.all('file').fold(bytes, (sum, f) => sum + (f['size'] as int)) <=
      maxAttached;

  String attach(String taskId, String name, Uint8List data) {
    if (data.length > maxAttachment) {
      throw ArgumentError('Attachments can be up to 10 MB.');
    }
    if (!roomFor(data.length)) {
      throw ArgumentError('Attachments can total up to 50 MB.');
    }
    final id = store.newId();
    store.change(Edit.change, () {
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

  List<Attachment> attachments(String taskId) => [
    for (final f in store.all('file'))
      if (f['taskId'] == taskId)
        (
          id: f['id'] as String,
          name: f['name'] as String,
          size: f['size'] as int,
        ),
  ];

  void removeAttachment(String id) =>
      store.change(Edit.removeFile, () => store.remove('file', id));

  /// Bytes nothing refers to any more. Run at start, when undo is empty.
  void dropOrphans() {
    for (final id in store.db.blobIds()) {
      if (store.get('file', id) == null) store.db.removeBlob(id);
    }
  }
}
