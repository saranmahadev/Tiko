import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/day.dart';
import '../ui/common.dart';

/// Search, saved views and bulk edit.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.deps,
    this.query = '',
    this.viewId,
  });

  final Deps deps;
  final String query;
  final String? viewId;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final _query = TextEditingController(text: widget.query);
  final _picked = <String>{};
  late bool _filtering = widget.query.isEmpty;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _bulk(String label, void Function(String id) apply) {
    final n = _picked.length;
    widget.deps.store.change(label, () {
      _picked.forEach(apply);
    });
    setState(_picked.clear);
    undoBar(context, widget.deps, '$label: $n tasks');
  }

  static const _filters = {
    'Open': 'is:open',
    'Done': 'is:done',
    'Waiting': 'is:waiting',
    'Late': 'is:late',
    'Someday': 'is:someday',
    'Repeating': 'is:repeating',
    'Priority 1': 'p=1',
    'Priority 1-2': 'p<=2',
    'Planned today': 'planned:today',
    'No date': 'planned:none',
    'Due this week': 'deadline<7d',
  };

  List<String> get _terms =>
      _query.text.split(' ').where((t) => t.isNotEmpty).toList();

  void _toggle(String term) => setState(() {
    final terms = _terms;
    terms.contains(term) ? terms.remove(term) : terms.add(term);
    _query.text = terms.join(' ');
  });

  @override
  Widget build(BuildContext context) => Watch(widget.deps, (context) {
    final planner = widget.deps.planner;
    final query = _query.text.trim();
    final results = query.isEmpty ? [] : planner.search(query);
    _picked.retainAll(results.map((t) => t.id).toSet());
    Widget action(String label, VoidCallback onPressed) => ActionChip(
      key: Key('bulk-$label'),
      label: Text(label),
      onPressed: onPressed,
    );
    return Screen(
      title: 'Search',
      actions: [
        if (widget.viewId != null)
          IconButton(
            tooltip: 'Remove saved view',
            icon: const Icon(Icons.bookmark_remove_outlined),
            onPressed: () {
              widget.deps.store.remove('view', widget.viewId!);
              Navigator.pop(context);
            },
          )
        else
          IconButton(
            tooltip: 'Save as view',
            icon: const Icon(Icons.bookmark_add_outlined),
            onPressed: () async {
              if (query.isEmpty) return;
              final name = await askText(context, 'Name this view');
              if (name != null && name.isNotEmpty) {
                planner.saveView(name, query);
              }
            },
          ),
      ],
      footer: _picked.isEmpty
          ? null
          : Wrap(
              spacing: 8,
              children: [
                action('Done', () => _bulk('Complete', planner.complete)),
                action(
                  'Today',
                  () => _bulk(
                    'Plan today',
                    (id) => planner.update(id, {
                      'planned': dayKey(planner.day),
                      'loose': null,
                      'someday': null,
                    }),
                  ),
                ),
                action(
                  'Tomorrow',
                  () => _bulk(
                    'Plan tomorrow',
                    (id) => planner.update(id, {
                      'planned': dayKey(addDays(planner.day, 1)),
                      'loose': null,
                      'someday': null,
                    }),
                  ),
                ),
                action(
                  'Priority 1',
                  () => _bulk(
                    'Set priority',
                    (id) => planner.update(id, {'priority': 1}),
                  ),
                ),
                action('Move', () async {
                  final projects = planner.projects().toList();
                  final chosen = await showDialog<String>(
                    context: context,
                    builder: (context) => SimpleDialog(
                      title: const Text('Move to'),
                      children: [
                        for (final (id, name) in [
                          ('', 'Inbox'),
                          for (final p in projects) (p.id, p.name),
                        ])
                          SimpleDialogOption(
                            onPressed: () => Navigator.pop(context, id),
                            child: Text(name),
                          ),
                      ],
                    ),
                  );
                  if (chosen == null || !mounted) return;
                  _bulk(
                    'Move',
                    (id) => planner.update(id, {
                      'projectId': chosen.isEmpty ? null : chosen,
                    }),
                  );
                }),
                action('Delete', () => _bulk('Delete', planner.delete)),
              ],
            ),
      children: [
        TextField(
          key: const Key('query'),
          controller: _query,
          decoration: const InputDecoration(
            labelText: 'Search or filter',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (_) => setState(() {}),
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final q in const [
              'is:open',
              'is:late',
              'deadline<7d',
              'p<=2',
              'is:repeating',
            ])
              ActionChip(
                label: Text(q),
                onPressed: () =>
                    setState(() => _query.text = '${_query.text} $q'.trim()),
              ),
          ],
        ),
        if (results.isNotEmpty)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('${results.length} found'),
              TextButton(
                key: const Key('select-all'),
                onPressed: () => setState(() {
                  _picked.length == results.length
                      ? _picked.clear()
                      : _picked.addAll(results.map((t) => t.id as String));
                }),
                child: const Text('Select all'),
              ),
            ],
          ),
        TextButton.icon(
          onPressed: () => setState(() => _filtering = !_filtering),
          icon: Icon(_filtering ? Icons.expand_less : Icons.expand_more),
          label: const Text('Filters'),
        ),
        if (_filtering)
          Wrap(
            spacing: 8,
            children: [
              for (final MapEntry(key: label, value: term) in _filters.entries)
                FilterChip(
                  key: Key('filter-$label'),
                  label: Text(label),
                  selected: _terms.contains(term),
                  onSelected: (_) => _toggle(term),
                ),
              for (final tag in {for (final t in planner.tasks()) ...t.tags})
                FilterChip(
                  label: Text('#$tag'),
                  selected: _terms.contains('#${tag.toLowerCase()}'),
                  onSelected: (_) => _toggle('#${tag.toLowerCase()}'),
                ),
            ],
          ),
        for (final t in results)
          Row(
            children: [
              Expanded(child: TaskRow(widget.deps, t, showDay: true)),
              IconButton(
                tooltip: 'Select ${t.title}',
                icon: Icon(
                  _picked.contains(t.id)
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                ),
                onPressed: () => setState(() {
                  _picked.contains(t.id)
                      ? _picked.remove(t.id)
                      : _picked.add(t.id as String);
                }),
              ),
            ],
          ),
        if (query.isNotEmpty && results.isEmpty) const Empty('No tasks match.'),
      ],
    );
  });
}
