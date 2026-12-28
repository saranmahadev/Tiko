import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

final _check = RegExp(r'^(\s*[-*] )\[([ xX])\] (.*)$');
final _inline = RegExp(
  r'\[([^\]]+)\]\(([^)\s]+)\)|(https?://[^\s)]*[^\s).,;:!?])'
  r'|\*\*([^*]+)\*\*|\*([^*]+)\*|`([^`]+)`',
);

/// Only web and mail links are followed.
bool safeLink(String url) =>
    url.startsWith('https://') ||
    url.startsWith('http://') ||
    url.startsWith('mailto:');

List<String> links(String text) => [
  for (final m in _inline.allMatches(text))
    if ((m[2] ?? m[3]) case final url? when safeLink(url)) url,
];

/// Flips the [n]th checklist item.
String toggleCheck(String text, int n) {
  var i = 0;
  return text
      .split('\n')
      .map((line) {
        final m = _check.firstMatch(line);
        if (m == null || i++ != n) return line;
        return '${m[1]}[${m[2] == ' ' ? 'x' : ' '}] ${m[3]}';
      })
      .join('\n');
}

/// Unticks every item, for templates.
String clearChecks(String text) =>
    text.replaceAll(RegExp(r'\[[xX]\] '), '[ ] ');

/// A small part of Markdown: headings, lists, checklists, code and emphasis.
class NotesView extends StatefulWidget {
  const NotesView(this.text, {super.key, this.onChanged, this.onLink});

  final String text;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onLink;

  @override
  State<NotesView> createState() => _NotesViewState();
}

class _NotesViewState extends State<NotesView> {
  final _taps = <TapGestureRecognizer>[];

  void _release() {
    for (final t in _taps) {
      t.dispose();
    }
    _taps.clear();
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  List<InlineSpan> _spans(String line) {
    final out = <InlineSpan>[];
    var at = 0;
    for (final m in _inline.allMatches(line)) {
      if (m.start > at) out.add(TextSpan(text: line.substring(at, m.start)));
      at = m.end;
      final url = m[2] ?? m[3];
      if (url != null) {
        final tap = TapGestureRecognizer()
          ..onTap = () {
            if (safeLink(url)) widget.onLink?.call(url);
          };
        _taps.add(tap);
        out.add(
          TextSpan(
            text: m[1] ?? url,
            style: const TextStyle(decoration: TextDecoration.underline),
            recognizer: tap,
          ),
        );
      } else if (m[4] != null) {
        out.add(
          TextSpan(
            text: m[4],
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        );
      } else if (m[5] != null) {
        out.add(
          TextSpan(
            text: m[5],
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      } else {
        out.add(
          TextSpan(
            text: m[6],
            style: const TextStyle(fontFamily: 'monospace'),
          ),
        );
      }
    }
    if (at < line.length) out.add(TextSpan(text: line.substring(at)));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    _release();
    final text = Theme.of(context).textTheme;
    final children = <Widget>[];
    var checks = 0, code = false;
    for (final line in widget.text.split('\n')) {
      if (line.trim() == '```') {
        code = !code;
        continue;
      }
      if (code) {
        children.add(
          Text(line, style: const TextStyle(fontFamily: 'monospace')),
        );
      } else if (_check.firstMatch(line) case final m?) {
        final n = checks++;
        children.add(
          CheckboxListTile(
            key: Key('tick-${m[3]}'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            dense: true,
            title: Text.rich(TextSpan(children: _spans(m[3]!))),
            value: m[2] != ' ',
            onChanged: widget.onChanged == null
                ? null
                : (_) => widget.onChanged!(toggleCheck(widget.text, n)),
          ),
        );
      } else if (line.startsWith('#')) {
        children.add(
          Text(
            line.replaceFirst(RegExp(r'^#+\s*'), ''),
            style: line.startsWith('##') ? text.titleMedium : text.titleLarge,
          ),
        );
      } else {
        final bullet = RegExp(r'^\s*[-*] ').firstMatch(line);
        children.add(
          Text.rich(
            TextSpan(
              children: [
                if (bullet != null) const TextSpan(text: '•  '),
                ..._spans(line.substring(bullet?.end ?? 0)),
              ],
            ),
          ),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}
