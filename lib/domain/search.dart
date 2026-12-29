import 'task.dart';

enum SearchFilter {
  open('Open'),
  done('Done'),
  high('High priority'),
  dated('Has a date');

  const SearchFilter(this.label);

  final String label;

  bool accepts(Task t) => switch (this) {
    open => !t.done,
    done => t.done,
    high => t.priority == 1,
    dated => t.date != null,
  };
}

/// Every word must be in the title or the notes, and every filter must pass.
bool matches(Task t, String words, Iterable<SearchFilter> filters) {
  final text = '${t.title}\n${t.notes}'.toLowerCase();
  return words
          .toLowerCase()
          .split(RegExp(r'\s+'))
          .every((w) => text.contains(w)) &&
      filters.every((f) => f.accepts(t));
}
