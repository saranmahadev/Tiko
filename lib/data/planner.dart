import 'dart:typed_data';

import '../domain/capacity.dart';
import '../domain/day.dart';
import '../domain/insight.dart';
import '../domain/outline.dart';
import '../domain/query.dart';
import '../domain/task.dart';
import 'life.dart';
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

  /// Moves the row at [from] to [to] within [shown].
  void reorder(List<Task> shown, int from, int to) =>
      store.change('Reorder', () {
        final next = [...shown];
        next.insert(to, next.removeAt(from));
        final slots = [for (final t in shown) t.order]..sort();
        // Tasks made in the same instant need distinct places.
        for (var i = 1; i < slots.length; i++) {
          if (slots[i] <= slots[i - 1]) slots[i] = slots[i - 1] + 0.001;
        }
        for (final (i, t) in next.indexed) {
          if (t.order != slots[i]) {
            store.put('task', {...store.get('task', t.id)!, 'order': slots[i]});
          }
        }
      });

  List<Task> backlinks(String id) =>
      tasks().where((t) => t.links.contains(id)).toList();

  /// text, number, date or choice.
  void addField(String name, String type, [List<String> options = const []]) =>
      store.put('field', {
        'id': store.newId(),
        'name': name,
        'type': type,
        'options': options,
      });

  String addMilestone(String projectId, String name, DateTime? date) {
    final id = store.newId();
    updateProject(projectId, {
      'milestones': [
        ...?store.get('project', projectId)!['milestones'] as List?,
        {'id': id, 'name': name, if (date != null) 'date': dayKey(date)},
      ],
    });
    return id;
  }

  (int, int) milestoneProgress(String projectId, String milestoneId) {
    final mine = inProject(projectId)
        .where((t) => t.milestoneId == milestoneId);
    return (mine.where((t) => t.done).length, mine.length);
  }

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
    if (t.closed || t.someday || !inSpace(t)) return false;
    if (t.start?.isAfter(day) ?? false) return false;
    if (t.blockedBy.any((id) => task(id)?.closed == false)) return false;
    final p = project(t.projectId);
    if (p == null || !p.sequential || t.parentId != null) return true;
    final next = inProject(p.id).where((x) => !x.closed).firstOrNull;
    return next?.id == t.id;
  }

  /// Planned for today, or due today or earlier.
  List<Task> today({required bool evening}) => sorted(
    tasks().where(
      (t) =>
          available(t) &&
          t.evening == evening &&
          t.loose == null &&
          (t.planned == day ||
              (t.deadline != null && !t.deadline!.isAfter(day))),
    ),
  );

  List<Task> doneOn(DateTime d) => tasks()
      .where(
        (t) => t.done && t.completedAt != null && dayOf(t.completedAt!) == d,
      )
      .toList();

  /// Deadline passed and still open.
  List<Task> late() => tasks()
      .where((t) => !t.closed && (t.deadline?.isBefore(day) ?? false))
      .toList();

  /// The last day a planned date covers.
  DateTime? plannedEnd(Task t) {
    final d = t.planned;
    if (d == null) return null;
    return switch (t.loose) {
      'week' => addDays(d, 7 - d.weekday),
      'month' => DateTime(d.year, d.month + 1, 0),
      _ => d,
    };
  }

  /// Planned for a day that has gone.
  List<Task> slipped() => tasks()
      .where(
        (t) =>
            !t.closed &&
            !t.someday &&
            !t.event &&
            inSpace(t) &&
            (plannedEnd(t)?.isBefore(day) ?? false),
      )
      .toList();

  /// Applies one choice per task: today, later, someday or drop.
  void freshStart(Map<String, String> choices) =>
      store.change('Fresh Start', () {
        for (final MapEntry(key: id, value: choice) in choices.entries) {
          update(id, switch (choice) {
            'today' => {'planned': dayKey(day), 'loose': null},
            'later' => {'planned': dayKey(addDays(day, 7)), 'loose': null},
            'someday' => {'planned': null, 'loose': null, 'someday': true},
            _ => {'status': 'dropped'},
          }, 'Fresh Start');
        }
      });

  /// Shares [tasks] over the next seven days, fewest first.
  void spread(List<Task> tasks) => store.change('Spread over the week', () {
    for (final (i, t) in tasks.indexed) {
      update(t.id, {
        'planned': dayKey(addDays(day, 1 + i % 7)),
        'loose': null,
      }, 'Spread over the week');
    }
  });

  void snooze(String id, Snooze choice) {
    final t = task(id)!;
    final later = now.add(const Duration(hours: 3));
    final (date, at) = switch (choice) {
      Snooze.laterToday => (dayOf(later), later.hour * 60 + later.minute),
      Snooze.tonight => (day, 19 * 60),
      Snooze.tomorrow => (addDays(day, 1), 9 * 60),
      Snooze.nextWeek => (addDays(day, 8 - day.weekday), 9 * 60),
    };
    update(id, {
      'planned': dayKey(date),
      'loose': null,
      'someday': null,
      'evening': choice == Snooze.tonight,
      'reminders': [
        ...t.reminders.where((r) => r['snooze'] != true),
        {'on': dayKey(date), 'at': at, 'snooze': true},
      ],
    }, 'Snooze');
  }

  void snoozeUntil(String id, DateTime at) {
    final t = task(id)!;
    update(id, {
      'planned': dayKey(at),
      'loose': null,
      'someday': null,
      'reminders': [
        ...t.reminders.where((r) => r['snooze'] != true),
        {'on': dayKey(at), 'at': at.hour * 60 + at.minute, 'snooze': true},
      ],
    }, 'Snooze');
  }

  /// Changes only the next occurrence: it becomes its own task and the
  /// series moves on.
  void editOccurrence(String id, Map<String, dynamic> changes) =>
      store.change('Edit one', () {
        final t = task(id)!;
        final copy = <String, dynamic>{
          ...t.doc,
          ...changes,
          'id': store.newId(),
          'seriesId': id,
          'repeat': null,
        }..removeWhere((_, v) => v == null);
        store.put('task', copy);
        skip(id);
      });

  void addEvent(String title, DateTime date, int at, int length) => add(title, {
    'planned': dayKey(date),
    'at': at,
    'estimate': length,
    'event': true,
  });

  void addCountdown(String name, DateTime date) => store.put('countdown', {
    'id': store.newId(),
    'name': name,
    'date': dayKey(date),
  });

  /// Days left to each countdown still ahead, soonest first.
  List<(String, int, String)> countdowns() => [
    for (final c in store.all('countdown'))
      if (daysBetween(day, parseDay(c['date'])!) >= 0)
        (
          c['name'] as String,
          daysBetween(day, parseDay(c['date'])!),
          c['id'] as String,
        ),
  ]..sort((a, b) => a.$2.compareTo(b.$2));

  List<Task> search(String query) =>
      tasks().where((t) => queryMatches(t, query, day)).toList();

  void saveView(String name, String query) =>
      store.put('view', {'id': store.newId(), 'name': name, 'query': query});

  /// (name, query, id).
  List<(String, String, String)> views() => [
    for (final v in store.all('view'))
      (v['name'] as String, v['query'] as String, v['id'] as String),
  ];

  List<Task> waiting() =>
      tasks().where((t) => !t.closed && t.status == 'waiting').toList();

  List<Task> someday() => tasks().where((t) => !t.closed && t.someday).toList();

  /// Ideas untouched for 90 days, due another look.
  List<Task> staleSomeday() => someday()
      .where((t) => daysBetween(t.updatedAt ?? now, now) >= 90)
      .toList();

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

  /// Free minutes in a day, as set by the person.
  int get freeMinutes =>
      int.tryParse(
        store.setting('freeMinutes${space.isEmpty ? '' : '.$space'}') ?? '',
      ) ??
      360;

  void setFreeMinutes(int minutes) => store.setSetting(
    'freeMinutes${space.isEmpty ? '' : '.$space'}',
    '$minutes',
  );

  /// The space being looked at; empty shows everything.
  String get space => store.setting('space') ?? '';

  List<String> spaces() => {
    for (final p in projects())
      if (p.space.isNotEmpty) p.space,
  }.toList()..sort();

  /// Loose tasks and projects without a space show everywhere.
  bool inSpace(Task t) {
    if (space.isEmpty) return true;
    final own = project(t.projectId)?.space ?? '';
    return own.isEmpty || own == space;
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

  /// Estimate corrections from one snapshot of the history, worked out once
  /// for each project and first tag.
  double Function(Task) factors() {
    final all = tasks().toList();
    final known = <(String?, String?), double>{};
    return (t) => known[(t.projectId, t.tags.firstOrNull)] ??= factorOf(t, all);
  }

  /// Replaces a task too big to start with a small first step for today.
  void shrink(String id, String step) => store.change('Shrink', () {
    final t = task(id)!;
    add(step, {
      'parentId': id,
      'projectId': t.projectId,
      'estimate': 15,
      'planned': dayKey(day),
    });
    update(id, {'planned': null, 'loose': null}, 'Shrink');
  });

  /// Correction learnt from timed tasks.
  double get estimateFactor => estimateFactorOf(tasks());

  List<Task> open() => tasks().where((t) => !t.event && available(t)).toList();

  /// Minutes planned on [d].
  int load(DateTime d) {
    final all = tasks().toList();
    return plannedMinutes(
      all.where(
        (t) => !t.closed && t.loose == null && t.planned == d && inSpace(t),
      ),
      factor: factors(),
    );
  }

  /// Postponed three times or more.
  List<Task> stuck() =>
      tasks().where((t) => !t.closed && t.postponed >= 3).toList();

  /// Keeps today's deadlines and light tasks; the rest wait until tomorrow.
  void lowEnergyDay() => store.change('Low-energy day', () {
    for (final t in [...today(evening: false), ...today(evening: true)]) {
      final light = t.energy == 'low' || (t.estimate ?? defaultEstimate) <= 15;
      final due = t.deadline != null && !t.deadline!.isAfter(day);
      if (!light && !due && !t.event) {
        update(t.id, {'planned': dayKey(addDays(day, 1))}, 'Low-energy day');
      }
    }
  });

  Doc? journal(DateTime d) => store.get('journal', dayKey(d));

  void writeJournal(DateTime d, String text, int? mood) =>
      store.put('journal', {'id': dayKey(d), 'text': text, 'mood': ?mood});

  /// Moves what is still open to tomorrow and notes how the day went.
  void shutdown(String line, int? mood) => store.change('Shutdown', () {
    for (final t in [...today(evening: false), ...today(evening: true)]) {
      if (t.event) continue;
      update(t.id, {'planned': dayKey(addDays(day, 1))}, 'Shutdown');
    }
    writeJournal(day, line, mood);
  });

  /// Projects with open tasks but none scheduled from today on.
  List<Project> stalled() => projects().where((p) {
    final open = inProject(p.id).where((t) => !t.closed).toList();
    return open.isNotEmpty &&
        !open.any(
          (t) =>
              (t.planned != null && !t.planned!.isBefore(day)) ||
              (t.deadline != null && !t.deadline!.isBefore(day)),
        );
  }).toList();

  void addGoal(
    String name,
    String why,
    List<String> projectIds, [
    List<String> habitIds = const [],
  ]) => store.put('goal', {
    'id': store.newId(),
    'name': name,
    'why': why,
    'projectIds': projectIds,
    'habitIds': habitIds,
  });

  /// Progress from tasks and habits together, 0 to 1.
  double goalShare(Doc goal) {
    final (done, total) = goalProgress(goal);
    final life = Life(store);
    final parts = [
      if (total > 0) done / total,
      for (final id in (goal['habitIds'] as List? ?? const []).cast<String>())
        if (store.get('habit', id) case final habit?) life.rate(habit),
    ];
    return parts.isEmpty ? 0 : parts.reduce((a, b) => a + b) / parts.length;
  }

  /// Done and total tasks across the goal's projects.
  (int, int) goalProgress(Doc goal) {
    final ids = (goal['projectIds'] as List).toSet();
    final mine = tasks().where(
      (t) => ids.contains(t.projectId) && t.status != 'dropped',
    );
    return (mine.where((t) => t.done).length, mine.length);
  }
}

enum Snooze { laterToday, tonight, tomorrow, nextWeek }
