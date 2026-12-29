import 'day.dart';
import 'repeat.dart';

/// A typed view over a task document.
class Task {
  Task(this.doc);

  /// The view of [doc], made once. Documents are replaced, never changed, so
  /// what was read from one stays true.
  factory Task.of(Map<String, dynamic> doc) => _views[doc] ??= Task(doc);

  static final _views = Expando<Task>();

  final Map<String, dynamic> doc;

  String get id => doc['id'] as String;
  String get title => doc['title'] as String? ?? '';
  String get notes => doc['notes'] as String? ?? '';
  String? get listId => doc['listId'] as String?;

  /// Set on a step of another task.
  String? get parentId => doc['parentId'] as String?;

  /// 1 is most urgent; 0 is unset.
  int get priority => (doc['priority'] as int? ?? 0).clamp(0, 3);

  /// The day the task is for.
  late final DateTime? date = parseDay(doc['date']);

  /// Minute of the day the reminder rings on [date].
  int? get remindAt => doc['remindAt'] as int?;

  /// Put aside, with no day.
  bool get someday => doc['someday'] as bool? ?? false;

  Repeat? get repeat => doc['repeat'] == null
      ? null
      : Repeat.fromDoc(Map<String, dynamic>.from(doc['repeat'] as Map));

  /// One of the examples offered on first run.
  bool get sample => doc['sample'] as bool? ?? false;

  bool get done => doc['completedAt'] != null;
  DateTime? get completedAt => _time('completedAt');
  DateTime? get deletedAt => _time('deletedAt');
  bool get deleted => doc['deletedAt'] != null;

  DateTime? _time(String key) {
    final ms = doc[key] as int?;
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }
}

/// A named group of tasks. Tasks in no list are in the Inbox.
class TaskList {
  const TaskList(this.doc);

  final Map<String, dynamic> doc;

  String get id => doc['id'] as String;
  String get name => doc['name'] as String? ?? '';
  String get icon => doc['icon'] as String? ?? 'folder';
}
