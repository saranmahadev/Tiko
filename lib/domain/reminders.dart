import '../platform/device.dart';
import 'day.dart';
import 'task.dart';

/// Quiet hours as minutes of the day; the window may cross midnight.
typedef Quiet = ({int from, int to});

/// Reads the `from-to` setting; null when quiet hours are off.
Quiet? quietHours(String? setting) {
  final parts = setting?.split('-');
  if (parts == null || parts.length != 2) return null;
  final from = int.tryParse(parts[0]), to = int.tryParse(parts[1]);
  return from == null || to == null ? null : (from: from, to: to);
}

bool isQuiet(Quiet quiet, int minute) => quiet.from <= quiet.to
    ? minute >= quiet.from && minute < quiet.to
    : minute >= quiet.from || minute < quiet.to;

/// When the task's reminder rings, moved past quiet hours.
DateTime? reminderTime(Task t, Quiet? quiet) {
  var day = t.date;
  var minute = t.remindAt;
  if (day == null || minute == null) return null;
  if (quiet != null && isQuiet(quiet, minute)) {
    // Past midnight the window ends the next morning.
    if (quiet.from > quiet.to && minute >= quiet.from) day = addDays(day, 1);
    minute = quiet.to;
  }
  return DateTime(day.year, day.month, day.day, minute ~/ 60, minute % 60);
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
    if (t.done || t.someday) continue;
    final at = reminderTime(t, quiet);
    if (at == null || !at.isAfter(now)) continue;
    out.add(
      Notice(
        t.id.hashCode & 0x3fffffff,
        at,
        hideTitles ? 'Tiko reminder' : t.title,
        // Quiet hours may have pushed it to the next morning.
        'Planned for ${shortDay(t.date!, dayOf(at)).toLowerCase()}',
      ),
    );
  }
  out.sort((a, b) => a.at.compareTo(b.at));
  return out.take(limit).toList();
}

/// Morning and evening summaries for the coming week.
List<Notice> digests(Iterable<Task> tasks, DateTime now) {
  final today = dayOf(now);
  final counts = <DateTime, int>{};
  for (final t in tasks) {
    final day = t.date;
    if (day != null && !t.done && t.parentId == null) {
      counts[day] = (counts[day] ?? 0) + 1;
    }
  }
  final out = <Notice>[];
  for (var i = 0; i < 7; i++) {
    final d = addDays(today, i);
    final count = counts[d];
    if (count == null) continue;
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
