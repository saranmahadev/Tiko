/// A start time for each task that fits, around what already has a time.
/// [busy] holds (start, length) in minutes of the day.
List<(T, int)> fitDay<T>(
  Iterable<(T, int)> wanted,
  List<(int, int)> busy, {
  required int from,
  int to = 18 * 60,
}) {
  final taken = [...busy]..sort((a, b) => a.$1.compareTo(b.$1));
  final out = <(T, int)>[];
  for (final (item, length) in wanted) {
    var at = from;
    for (final (start, size) in taken) {
      if (at + length <= start) break;
      if (start + size > at) at = start + size;
    }
    if (at + length > to) continue;
    out.add((item, at));
    taken
      ..add((at, length))
      ..sort((a, b) => a.$1.compareTo(b.$1));
  }
  return out;
}
