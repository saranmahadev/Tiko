import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/theme.dart';
import '../ui/common.dart';
import '../ui/kit.dart';
import 'completed_screen.dart';
import 'list_icons.dart';
import 'list_screen.dart';
import 'trash_screen.dart';

class ListsScreen extends StatelessWidget {
  const ListsScreen({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final lists = planner.lists();
    int open(String id) => planner.inList(id).where((t) => !t.done).length;

    Widget row(
      IconData icon,
      String name,
      int? count,
      Widget Function() to, {
      bool hero = false,
    }) {
      final tone = Tone.of(context);
      final text = Theme.of(context).textTheme;
      final color = hero ? tone.onHero : null;
      return TCard(
        hero: hero,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        onTap: () => push(context, to()),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                name,
                style: text.titleMedium!.copyWith(color: color),
              ),
            ),
            if (count != null)
              Text('$count', style: text.labelLarge!.copyWith(color: color)),
            Icon(Icons.chevron_right, color: color),
          ],
        ),
      );
    }

    return TPage(
      title: 'Lists',
      actions: [
        RoundButton(Icons.add, 'New list', onTap: () => newList(context, deps)),
      ],
      children: [
        row(
          Icons.inbox_outlined,
          'Inbox',
          planner.inbox().length,
          () => ListScreen(deps: deps, kind: ListKind.inbox),
          hero: true,
        ),
        const Heading('My lists'),
        for (final list in lists)
          row(
            listIcons[list.icon] ?? Icons.folder_outlined,
            list.name,
            open(list.id),
            () => ListScreen(deps: deps, id: list.id),
          ),
        if (lists.isEmpty)
          Blank('Make your first list', onTap: () => newList(context, deps)),
        const Heading('Other'),
        row(
          Icons.hourglass_empty,
          'Someday',
          planner.someday().length,
          () => ListScreen(deps: deps, kind: ListKind.someday),
        ),
        row(
          Icons.task_alt,
          'Completed',
          planner.tasks().where((t) => t.done && t.parentId == null).length,
          () => CompletedScreen(deps: deps),
        ),
        row(
          Icons.delete_outline,
          'Trash',
          planner.trash().length,
          () => TrashScreen(deps: deps),
        ),
      ],
    );
  });
}

/// Name and icon, in one sheet.
Future<void> newList(BuildContext context, Deps deps) async {
  final made = await openSheet<(String, String)>(
    context,
    'New list',
    (sheet) => [const _NewList()],
  );
  if (made == null) return;
  deps.planner.addList(made.$1, icon: made.$2);
}

class _NewList extends StatefulWidget {
  const _NewList();

  @override
  State<_NewList> createState() => _NewListState();
}

class _NewListState extends State<_NewList> {
  final _name = TextEditingController();
  String _icon = 'folder';
  bool _missing = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _make() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _missing = true);
      return;
    }
    Navigator.pop(context, (name, _icon));
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('list-name'),
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() => _missing = false),
          onSubmitted: (_) => _make(),
          decoration: InputDecoration(
            labelText: 'Name',
            errorText: _missing ? 'Give the list a name' : null,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            for (final MapEntry(key: id, value: icon) in listIcons.entries)
              IconButton(
                key: Key('icon-$id'),
                tooltip: '$id icon',
                isSelected: _icon == id,
                onPressed: () => setState(() => _icon = id),
                icon: Icon(icon),
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: _icon == id
                      ? s.primary
                      : Tone.of(context).card,
                  foregroundColor: _icon == id ? s.onPrimary : s.onSurface,
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          key: const Key('create-list'),
          onPressed: _make,
          icon: const Icon(Icons.check),
          label: const Text('Create list'),
        ),
      ],
    );
  }
}
