import 'dart:math';

import 'day.dart';

enum RepeatUnit { day, week, month, year }

/// How a task comes back: every so many days, weeks, months or years.
class Repeat {
  const Repeat({required this.unit, this.every = 1, this.anchorDay});

  final RepeatUnit unit;
  final int every;

  /// The day of month aimed for, so the 31st survives short months.
  final int? anchorDay;

  factory Repeat.fromDoc(Map<String, dynamic> d) => Repeat(
    unit: RepeatUnit.values.byName(d['unit'] as String),
    // Less than one would never move on.
    every: max(d['every'] as int? ?? 1, 1),
    anchorDay: d['anchorDay'] as int?,
  );

  Map<String, dynamic> toDoc() => {
    'unit': unit.name,
    'every': every,
    'anchorDay': ?anchorDay,
  };

  String get label =>
      every == 1 ? 'Every ${unit.name}' : 'Every $every ${unit.name}s';

  /// The occurrence after [from].
  DateTime next(DateTime from) => switch (unit) {
    RepeatUnit.day => addDays(from, every),
    RepeatUnit.week => addDays(from, 7 * every),
    RepeatUnit.month => _inMonth(from.year, from.month + every, from),
    RepeatUnit.year => _inMonth(from.year + every, from.month, from),
  };

  DateTime _inMonth(int year, int month, DateTime from) {
    final last = DateTime(year, month + 1, 0);
    final want = anchorDay ?? from.day;
    return DateTime(last.year, last.month, want > last.day ? last.day : want);
  }
}
