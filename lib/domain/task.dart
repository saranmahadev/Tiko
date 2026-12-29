import '../data/store.dart';
import 'day.dart';
import 'repeat.dart';

/// A typed view over a task document.
class Task {
  const Task(this.doc);

  final Doc doc;

  String get id => doc['id'] as String;
  String get title => doc['title'] as String? ?? '';
  String get notes => doc['notes'] as String? ?? '';
  String? get projectId => doc['projectId'] as String?;
  String? get parentId => doc['parentId'] as String?;
  List<String> get tags => _strings('tags');

  /// 1 is most urgent; 0 is unset.
  int get priority => doc['priority'] as int? ?? 0;
  int? get estimate => doc['estimate'] as int?;

  /// The person's own order; newer tasks come last by default.
  num get order => doc['order'] as num? ?? doc['createdAt'] as num? ?? 0;

  /// A private appointment: it takes time but is not ticked off.
  bool get event => doc['event'] as bool? ?? false;

  /// Minutes from UTC, when the time is kept in one zone.
  int? get zone => doc['zone'] as int?;

  /// Minute of the day the if-then cue rings.
  int? get cueAt => doc['cueAt'] as int?;
  String get section => doc['section'] as String? ?? '';
  String? get milestoneId => doc['milestoneId'] as String?;
  String get energy => doc['energy'] as String? ?? '';
  String get place => doc['place'] as String? ?? '';

  /// open, doing, waiting, done or dropped.
  String get status => doc['status'] as String? ?? 'open';
  bool get done => status == 'done';
  bool get closed => status == 'done' || status == 'dropped';

  DateTime? get start => parseDay(doc['start']);
  DateTime? get planned => parseDay(doc['planned']);
  DateTime? get deadline => parseDay(doc['deadline']);

  /// The day the task belongs to.
  DateTime? get when => planned ?? deadline;

  /// Minute of the day on the planned date.
  int? get at => doc['at'] as int?;

  /// `week` or `month` when the planned date is only that precise.
  String? get loose => doc['loose'] as String?;
  bool get evening => doc['evening'] as bool? ?? false;
  bool get someday => doc['someday'] as bool? ?? false;
  Repeat? get repeat => doc['repeat'] == null
      ? null
      : Repeat.fromDoc(Map<String, dynamic>.from(doc['repeat'] as Map));
  List<Map<String, dynamic>> get reminders => [
    for (final r in doc['reminders'] as List? ?? const [])
      Map<String, dynamic>.from(r as Map),
  ];
  List<String> get blockedBy => _strings('blockedBy');
  List<String> get links => _strings('links');
  String get waitingFor => doc['waitingFor'] as String? ?? '';
  DateTime? get followUp => parseDay(doc['followUp']);
  Map<String, String> get custom =>
      Map<String, String>.from(doc['custom'] as Map? ?? const {});
  String get ifThen => doc['ifThen'] as String? ?? '';

  /// How often the planned date was pushed later.
  int get postponed => doc['postponed'] as int? ?? 0;

  /// Minutes of focus logged.
  int get spent => doc['spent'] as int? ?? 0;
  DateTime? get createdAt => _time('createdAt');
  DateTime? get completedAt => _time('completedAt');
  DateTime? get updatedAt => _time('updatedAt');
  DateTime? get deletedAt => _time('deletedAt');

  List<String> _strings(String key) =>
      (doc[key] as List? ?? const []).cast<String>();

  DateTime? _time(String key) {
    final ms = doc[key] as int?;
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }
}

class Project {
  const Project(this.doc);

  final Doc doc;

  String get id => doc['id'] as String;
  String get name => doc['name'] as String? ?? '';
  String get area => doc['area'] as String? ?? 'Personal';
  String get space => doc['space'] as String? ?? '';
  String get outcome => doc['outcome'] as String? ?? '';
  String get notes => doc['notes'] as String? ?? '';
  List<String> get sections =>
      (doc['sections'] as List? ?? const []).cast<String>();

  /// (id, name, date).
  List<(String, String, DateTime?)> get milestones => [
    for (final m in doc['milestones'] as List? ?? const [])
      ((m as Map)['id'] as String, m['name'] as String, parseDay(m['date'])),
  ];

  /// Only the next action is shown elsewhere.
  bool get sequential => doc['sequential'] as bool? ?? false;
  bool get archived => doc['archived'] as bool? ?? false;
}
