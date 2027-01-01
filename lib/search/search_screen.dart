import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/search.dart';
import '../domain/task.dart';
import '../tasks/task_card.dart';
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
  final _words = TextEditingController();
  final _on = <SearchFilter>{};

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  void _toggle(SearchFilter filter) => setState(() {
    if (_on.remove(filter)) return;
    _on.add(filter);
    // Open and done cannot both be true.
    if (filter == SearchFilter.open) _on.remove(SearchFilter.done);
    if (filter == SearchFilter.done) _on.remove(SearchFilter.open);
  });

  @override
  Widget build(BuildContext context) => Watch(widget.deps, (context) {
    final words = _words.text.trim();
    final idle = words.isEmpty && _on.isEmpty;
    final found = idle
        ? const <Task>[]
        : (widget.deps.planner.search(words, _on)
            ..sort((a, b) => (a.done ? 1 : 0) - (b.done ? 1 : 0)));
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
            for (final filter in SearchFilter.values)
              Pill(
                filter.label,
                on: _on.contains(filter),
                onTap: () => _toggle(filter),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (idle)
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
