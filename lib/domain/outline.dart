typedef OutlineLine = ({String title, bool child});

/// One task per line; indented lines are subtasks of the line above.
List<OutlineLine> parseOutline(String text) {
  final out = <OutlineLine>[];
  for (final line in text.split('\n')) {
    final title = line.trim().replaceFirst(RegExp(r'^[-*•]\s*'), '');
    if (title.isEmpty) continue;
    final indented = line.startsWith(RegExp(r'\s'));
    out.add((title: title, child: indented && out.isNotEmpty));
  }
  return out;
}
