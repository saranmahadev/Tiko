import 'day.dart';

/// How a task comes back.
class Repeat {
  const Repeat({
    required this.unit,
    this.every = 1,
    this.fromCompletion = false,
    this.weekdays = const [],
    this.monthRule = 'day',
    this.anchorDay,
    this.left,
    this.until,
    this.paused = false,
  });

  /// day, week, month or year.
  final String unit;
  final int every;
  final bool fromCompletion;

  /// 1 (Monday) to 7, for weekly repeats.
  final List<int> weekdays;

  /// `day`, `lastDay` or `lastWeekday` (last Friday and the like).
  final String monthRule;

  /// The day of month aimed for, so 31 survives short months.
  final int? anchorDay;

  /// Occurrences still to come after this one; null means no limit.
  final int? left;
  final DateTime? until;
  final bool paused;

  factory Repeat.fromDoc(Map<String, dynamic> d) => Repeat(
    unit: d['unit'] as String,
    every: d['every'] as int? ?? 1,
    fromCompletion: d['fromCompletion'] as bool? ?? false,
    weekdays: (d['weekdays'] as List? ?? const []).cast<int>(),
    monthRule: d['monthRule'] as String? ?? 'day',
    anchorDay: d['anchorDay'] as int?,
    left: d['left'] as int?,
    until: parseDay(d['until']),
    paused: d['paused'] as bool? ?? false,
  );

  Map<String, dynamic> toDoc() => {
    'unit': unit,
    'every': every,
    'fromCompletion': fromCompletion,
    'weekdays': weekdays,
    'monthRule': monthRule,
    'anchorDay': ?anchorDay,
    'left': ?left,
    if (until != null) 'until': dayKey(until!),
    'paused': paused,
  };

  String get label {
    final n = every == 1 ? 'Every $unit' : 'Every $every ${unit}s';
    final days = weekdays.map((d) => weekdayNames[d - 1]).join(', ');
    return days.isEmpty ? n : '$n on $days';
  }

  /// The occurrence after [from], or null when the series is over.
  DateTime? next(DateTime from) {
    if (paused || left == 0) return null;
    final result = _step(from);
    if (until != null && result.isAfter(until!)) return null;
    return result;
  }

  DateTime _step(DateTime from) {
    switch (unit) {
      case 'day':
        return addDays(from, every);
      case 'week':
        if (weekdays.isEmpty) return addDays(from, 7 * every);
        final sorted = [...weekdays]..sort();
        for (final d in sorted) {
          if (d > from.weekday) return addDays(from, d - from.weekday);
        }
        return addDays(from, 7 * every - from.weekday + sorted.first);
      case 'year':
        return _inMonth(from.year + every, from.month, from);
      default:
        return _inMonth(from.year, from.month + every, from);
    }
  }

  DateTime _inMonth(int year, int month, DateTime from) {
    final last = DateTime(year, month + 1, 0);
    if (monthRule == 'lastDay') return last;
    if (monthRule == 'lastWeekday') {
      return addDays(last, -((last.weekday - from.weekday + 7) % 7));
    }
    final want = fromCompletion ? from.day : anchorDay ?? from.day;
    return DateTime(last.year, last.month, want > last.day ? last.day : want);
  }
}
