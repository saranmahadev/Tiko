import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../ui/common.dart';
import '../ui/kit.dart';

/// Words plus a few filters.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.deps});

  final Deps deps;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _filters = {
    'Open': 'is:open',
    'Done': 'is:done',
    'High priority': 'p=1',
    'Has a date': '!planned:none',
  };

  final _words = TextEditingController();
  final _on = <String>{};

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  void _toggle(String name) => setState(() {
    if (!_on.remove(name)) {
      _on.add(name);
      if (name == 'Open') _on.remove('Done');
      if (name == 'Done') _on.remove('Open');
    }
  });

  @override
  Widget build(BuildContext context) => Watch(widget.deps, (context) {
    final query = [
      _words.text.trim(),
      for (final name in _on) _filters[name]!,
    ].where((t) => t.isNotEmpty).join(' ');
    final found = query.isEmpty
        ? const []
        : (widget.deps.planner.search(query)
            ..sort((a, b) => (a.closed ? 1 : 0) - (b.closed ? 1 : 0)));
    return TPage(
      title: 'Search',
      children: [
        TextField(
          key: const Key('query'),
          controller: _words,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Find a task',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final name in _filters.keys)
              Pill(name, on: _on.contains(name), onTap: () => _toggle(name)),
          ],
        ),
        const SizedBox(height: 8),
        if (query.isEmpty)
          const Blank('Type a word, or tap a filter.')
        else ...[
          Heading('${found.length} found'),
          for (final t in found.take(200))
            TaskCard(widget.deps, t, showDay: true),
        ],
      ],
    );
  });
}
