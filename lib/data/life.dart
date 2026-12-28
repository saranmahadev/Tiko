import '../domain/day.dart';
import 'store.dart';

/// Focus sessions, habits and routines.
class Life {
  Life(this.store);

  final Store store;

  DateTime get day => dayOf(store.clock());

  /// Newest first.
  List<Doc> sessions() =>
      store.all('session').toList()
        ..sort((a, b) => (b['at'] as int).compareTo(a['at'] as int));

  void logTime(String? taskId, int minutes) => store.change('Log time', () {
    store.put('session', {
      'id': store.newId(),
      'taskId': ?taskId,
      'minutes': minutes,
      'at': store.clock().millisecondsSinceEpoch,
    });
    _spend(taskId, minutes);
  });

  void editSession(String id, int minutes) => store.change('Edit time', () {
    final s = store.get('session', id)!;
    store.put('session', {...s, 'minutes': minutes});
    _spend(s['taskId'] as String?, minutes - (s['minutes'] as int));
  });

  void _spend(String? taskId, int minutes) {
    final task = taskId == null ? null : store.get('task', taskId);
    if (task == null) return;
    store.put('task', {
      ...task,
      'spent': (task['spent'] as int? ?? 0) + minutes,
    });
  }

  String addHabit(
    String name, {
    String measure = 'yes',
    int target = 1,
    int perWeek = 7,
  }) {
    final id = store.newId();
    store.change('Add habit', () {
      store.put('habit', {
        'id': id,
        'name': name,
        'measure': measure,
        'target': target,
        'perWeek': perWeek,
        'days': <String, dynamic>{},
        'rest': <String>[],
      });
    });
    return id;
  }

  Doc habit(String id) => store.get('habit', id)!;

  int value(Doc habit, DateTime d) =>
      (habit['days'] as Map)[dayKey(d)] as int? ?? 0;

  bool met(Doc habit, DateTime d) =>
      value(habit, d) >= (habit['target'] as int);

  bool resting(Doc habit, DateTime d) =>
      (habit['rest'] as List).contains(dayKey(d));

  void mark(String id, DateTime d, int value) {
    final done = value >= (habit(id)['target'] as int);
    store.change(done ? 'Complete habit' : 'Mark habit', () {
      store.put('habit', {
        ...habit(id),
        'days': {...habit(id)['days'] as Map, dayKey(d): value},
      });
    });
  }

  /// Turns a rest day on or off.
  void rest(String id, DateTime d) {
    final days = [...habit(id)['rest'] as List];
    days.contains(dayKey(d)) ? days.remove(dayKey(d)) : days.add(dayKey(d));
    store.put('habit', {...habit(id), 'rest': days});
  }

  /// Days in a row for daily habits, weeks in a row for weekly ones. Today, or
  /// this week, does not break it while there is still time.
  int streak(Doc habit) {
    final perWeek = habit['perWeek'] as int;
    final first = [...(habit['days'] as Map).keys.cast<String>()]..sort();
    if (first.isEmpty) return 0;
    final since = parseDay(first.first)!;
    var count = 0;
    if (perWeek >= 7) {
      for (var d = day; !d.isBefore(since); d = addDays(d, -1)) {
        if (met(habit, d)) {
          count++;
        } else if (!resting(habit, d) && d != day) {
          break;
        }
      }
      return count;
    }
    final thisWeek = addDays(day, 1 - day.weekday);
    for (var w = thisWeek; !addDays(w, 6).isBefore(since); w = addDays(w, -7)) {
      final hits = [
        for (var i = 0; i < 7; i++)
          if (met(habit, addDays(w, i))) 1,
      ].length;
      if (hits >= perWeek) {
        count++;
      } else if (w != thisWeek) {
        break;
      }
    }
    return count;
  }

  /// Share of expected days met over the last 30, from the first mark.
  double rate(Doc habit) {
    final keys = [...(habit['days'] as Map).keys.cast<String>()]..sort();
    if (keys.isEmpty) return 0;
    var from = addDays(day, -29);
    final first = parseDay(keys.first)!;
    if (first.isAfter(from)) from = first;
    var counted = 0, hits = 0;
    for (var d = from; !d.isAfter(day); d = addDays(d, 1)) {
      if (met(habit, d)) hits++;
      if (!resting(habit, d)) counted++;
    }
    final expected = counted * (habit['perWeek'] as int) / 7;
    return expected == 0 ? 0 : (hits / expected).clamp(0, 1).toDouble();
  }

  void addRoutine(String name, List<(String, int)> steps) =>
      store.put('routine', {
        'id': store.newId(),
        'name': name,
        'steps': [
          for (final (title, minutes) in steps)
            {'title': title, 'minutes': minutes},
        ],
      });
}
