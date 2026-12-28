import 'day.dart';
import 'task.dart';

/// Terms are joined by `&` or spaces and all must match; `!` negates one.
///
/// Words, `#tag`, `p<=2`, `deadline<7d`, `planned:today`, `planned:none`,
/// `is:open|done|waiting|late|someday|repeating`.
bool queryMatches(Task t, String query, DateTime today) {
  final terms = query.toLowerCase().split(RegExp(r'[&\s]+'));
  for (var term in terms) {
    if (term.isEmpty) continue;
    final not = term.startsWith('!') && term.length > 1;
    if (not) term = term.substring(1);
    if (_term(t, term, today) == not) return false;
  }
  return true;
}

final _priority = RegExp(r'^p(<=|>=|<|>|=)([1-4])$');
final _date = RegExp(r'^(deadline|planned|start)(<|>|:|=)(\w+)$');

bool _term(Task t, String term, DateTime today) {
  if (term.startsWith('#')) {
    final tag = term.substring(1);
    return t.tags.any((x) {
      final own = x.toLowerCase();
      return own == tag || own.startsWith('$tag/');
    });
  }
  if (_priority.firstMatch(term) case final m?) {
    final p = t.priority, n = int.parse(m[2]!);
    return p != 0 && _compare(p, m[1]!, n);
  }
  if (_date.firstMatch(term) case final m?) {
    final date = switch (m[1]) {
      'deadline' => t.deadline,
      'planned' => t.planned,
      _ => t.start,
    };
    final value = m[3]!;
    if (value == 'none') return date == null;
    if (date == null) return false;
    final away = daysBetween(today, date);
    final wanted = switch (value) {
      'today' => 0,
      'tomorrow' => 1,
      _ => int.tryParse(value.replaceAll('d', '')),
    };
    if (wanted == null) return false;
    return _compare(away, m[2] == ':' ? '=' : m[2]!, wanted);
  }
  return switch (term) {
    'is:open' => !t.closed,
    'is:done' => t.done,
    'is:waiting' => t.status == 'waiting',
    'is:late' => !t.closed && (t.deadline?.isBefore(today) ?? false),
    'is:someday' => t.someday,
    'is:repeating' => t.repeat != null,
    _ =>
      t.title.toLowerCase().contains(term) ||
          t.notes.toLowerCase().contains(term) ||
          t.tags.any((x) => x.toLowerCase().contains(term)),
  };
}

bool _compare(int a, String op, int b) => switch (op) {
  '<' => a < b,
  '<=' => a <= b,
  '>' => a > b,
  '>=' => a >= b,
  _ => a == b,
};
