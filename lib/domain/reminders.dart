import '../platform/device.dart';
import 'day.dart';
import 'task.dart';

String reminderLabel(Map<String, dynamic> r) {
  final at = clockText(r['at'] as int);
  final always = r['persistent'] == true ? ', until answered' : '';
  if (r['on'] != null) return '${r['on']} at $at$always';
  final days = r['days'] as int;
  final from = r['from'] == 'deadline' ? 'deadline' : 'planned day';
  return '${days == 0 ? 'On the' : '$days day${days == 1 ? '' : 's'} before'} '
      '$from, $at$always';
}

/// Quiet hours as minutes of the day; the window may cross midnight.
typedef Quiet = ({int from, int to});

DateTime? reminderTime(Task t, Map<String, dynamic> r, Quiet? quiet) {
  final DateTime? day;
  if (r['on'] != null) {
    day = parseDay(r['on']);
  } else {
    final base = r['from'] == 'deadline' ? t.deadline : t.planned;
    day = base == null ? null : addDays(base, -(r['days'] as int));
  }
  if (day == null) return null;
  var minute = r['at'] as int;
  var on = day;
  if (quiet != null && r['persistent'] != true) {
    final crosses = quiet.from > quiet.to;
    final inside = crosses
        ? minute >= quiet.from || minute < quiet.to
        : minute >= quiet.from && minute < quiet.to;
    if (inside) {
      if (crosses && minute >= quiet.from) on = addDays(on, 1);
      minute = quiet.to;
    }
  }
  if (t.zone case final zone?) {
    return DateTime.utc(
      on.year,
      on.month,
      on.day,
      minute ~/ 60,
      minute % 60,
    ).subtract(Duration(minutes: zone)).toLocal();
  }
  return DateTime(on.year, on.month, on.day, minute ~/ 60, minute % 60);
}

/// The next notifications to hand to the phone, soonest first.
List<Notice> notices(
  Iterable<Task> tasks,
  DateTime now, {
  Quiet? quiet,
  int limit = 60,
  bool hideTitles = false,
}) {
  final out = <Notice>[];
  for (final t in tasks) {
    if (t.closed || t.someday) continue;
    if (t.ifThen.isNotEmpty && t.cueAt != null) {
      // On the planned day, or each day of the coming week.
      final today = dayOf(now);
      for (var i = 0; i < 7; i++) {
        final d = t.planned ?? addDays(today, i);
        final at = DateTime(
          d.year,
          d.month,
          d.day,
          t.cueAt! ~/ 60,
          t.cueAt! % 60,
        );
        if (at.isAfter(now)) {
          out.add(
            Notice(
              (t.id.hashCode ^ (997 + i)) & 0x3fffffff,
              at,
              hideTitles ? 'Tiko reminder' : 'When ${t.ifThen}',
              hideTitles ? '' : t.title,
            ),
          );
        }
        if (t.planned != null) break;
      }
    }
    for (final (i, r) in t.reminders.indexed) {
      var at = reminderTime(t, r, quiet);
      if (at == null) continue;
      // A persistent reminder comes back every hour until the task is done.
      final repeats = r['persistent'] == true ? 4 : 1;
      for (var n = 0; n < repeats; n++) {
        final when = at.add(Duration(hours: n));
        if (when.isAfter(now)) {
          out.add(
            Notice(
              (t.id.hashCode ^ (i * 31 + n)) & 0x3fffffff,
              when,
              hideTitles ? 'Tiko reminder' : t.title,
              t.deadline == null
                  ? 'Planned'
                  : 'Deadline ${dayKey(t.deadline!)}',
            ),
          );
        }
      }
    }
  }
  out.sort((a, b) => a.at.compareTo(b.at));
  return out.take(limit).toList();
}

/// Morning and evening summaries for the coming week.
List<Notice> digests(Iterable<Task> tasks, DateTime now) {
  final today = dayOf(now);
  final out = <Notice>[];
  for (var i = 0; i < 7; i++) {
    final d = addDays(today, i);
    final count = tasks
        .where((t) => !t.closed && !t.event && t.planned == d)
        .length;
    if (count == 0) continue;
    for (final (slot, hour, body) in [
      (1, 8, '$count planned today'),
      (2, 20, '$count still open'),
    ]) {
      final at = DateTime(d.year, d.month, d.day, hour);
      if (at.isAfter(now)) {
        out.add(Notice(0x40000000 + i * 10 + slot, at, 'Tiko', body));
      }
    }
  }
  return out;
}
