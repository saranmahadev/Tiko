import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../capture/add_sheet.dart';
import '../design/theme.dart';
import '../domain/day.dart';
import '../domain/task.dart';
import '../ui/common.dart';
import '../ui/kit.dart';
import '../ui/pickers.dart';

enum ListKind { project, inbox, someday }

/// One list. Long press a task to choose several.
class ListScreen extends StatefulWidget {
  const ListScreen({
    super.key,
    required this.deps,
    this.id,
    this.kind = ListKind.project,
  });

  final Deps deps;
  final String? id;
  final ListKind kind;

  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  final _selected = <String>{};

  Deps get deps => widget.deps;

  List<Task> get _tasks {
    final planner = deps.planner;
    return planner.sorted(switch (widget.kind) {
      ListKind.inbox => planner.inbox(),
      ListKind.someday => planner.someday(),
      ListKind.project => planner.inProject(widget.id!),
    });
  }

  void _toggle(String id) => setState(() {
    if (!_selected.remove(id)) _selected.add(id);
  });

  /// Applies one change to everything chosen, as one step to undo.
  void _bulk(String message, String label, void Function(Task) apply) {
    final chosen = _tasks.where((t) => _selected.contains(t.id)).toList();
    deps.store.change(label, () {
      chosen.forEach(apply);
    });
    setState(_selected.clear);
    undoBar(context, deps, '$message ${chosen.length}');
  }

  Future<void> _manage(String name) async {
    final id = widget.id!;
    final planner = deps.planner;
    final action = await openSheet<String>(
      context,
      name,
      (sheet) => [
        Option(
          'Rename',
          icon: Icons.edit_outlined,
          onTap: () => Navigator.pop(sheet, 'rename'),
        ),
        Option(
          'Delete list',
          icon: Icons.delete_outline,
          onTap: () => Navigator.pop(sheet, 'delete'),
        ),
      ],
    );
    if (!mounted) return;
    if (action == 'rename') {
      final next = await askText(context, 'List name', initial: name);
      if (next != null && next.isNotEmpty) {
        planner.updateProject(id, {'name': next});
      }
    } else if (action == 'delete') {
      if (await confirm(
            context,
            'Delete "$name"?',
            body: 'Its tasks move to Inbox.',
            yes: 'Delete',
          ) &&
          mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        planner.deleteProject(id);
        messenger
          ..removeCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('List deleted')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final project = planner.project(widget.id);
    if (widget.kind == ListKind.project && project == null) {
      return const Scaffold(body: SizedBox());
    }
    final name = switch (widget.kind) {
      ListKind.inbox => 'Inbox',
      ListKind.someday => 'Someday',
      ListKind.project => project!.name,
    };
    final tasks = _tasks;
    final open = tasks.where((t) => !t.closed).toList();
    final done = tasks.where((t) => t.done).toList();
    final choosing = _selected.isNotEmpty;

    Widget card(Task t) => TaskCard(
      deps,
      t,
      showDay: true,
      showList: widget.kind == ListKind.someday,
      onLongPress: () => _toggle(t.id),
      selected: choosing ? _selected.contains(t.id) : null,
      onSelect: () => _toggle(t.id),
    );

    return PopScope(
      canPop: !choosing,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(_selected.clear);
      },
      child: TPage(
        title: choosing ? '${_selected.length} selected' : name,
        sub: choosing || widget.kind != ListKind.project
            ? null
            : '${open.length} open · ${done.length} done',
        actions: [
          if (choosing)
            RoundButton(
              Icons.close,
              'Stop selecting',
              onTap: () => setState(_selected.clear),
            )
          else if (widget.kind == ListKind.project)
            RoundButton(
              Icons.more_horiz,
              'Rename or delete list',
              onTap: () => _manage(name),
            ),
        ],
        footer: choosing
            ? _bar()
            : widget.kind == ListKind.someday
            ? null
            : FilledButton.icon(
                key: const Key('add-here'),
                onPressed: () =>
                    showAddSheet(context, deps, projectId: widget.id),
                icon: const Icon(Icons.add),
                label: Text('Add to $name', textAlign: TextAlign.center),
              ),
        children: [
          if (widget.kind == ListKind.project && tasks.isNotEmpty) ...[
            Bar(done.length / tasks.length),
            const SizedBox(height: 10),
          ],
          if (tasks.isEmpty)
            Blank(
              widget.kind == ListKind.someday
                  ? 'Ideas for later land here.'
                  : 'Nothing here yet.',
            ),
          for (final t in open) card(t),
          if (done.isNotEmpty) ...[
            Heading('Done', trailing: '${done.length}'),
            for (final t in done) card(t),
          ],
          if (!choosing && open.length > 1)
            Text(
              'Long press to select several',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  });

  Widget _bar() {
    final planner = deps.planner;
    final tone = Tone.of(context);
    Widget act(IconData icon, String label, VoidCallback onTap) => Expanded(
      child: InkWell(
        key: Key('bulk-$label'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: tone.onHero),
              const SizedBox(height: 4),
              FittedBox(child: Text(label)),
            ],
          ),
        ),
      ),
    );
    return TCard(
      hero: true,
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          act(Icons.check, 'Done', () {
            _bulk('Finished', 'Complete task', (t) {
              if (!t.done) planner.complete(t.id);
            });
          }),
          act(Icons.calendar_today_outlined, 'Move', () async {
            final picked = await pickWhen(context, planner.day);
            if (picked == null || !mounted) return;
            final day = picked.value;
            _bulk(
              day == null
                  ? 'Moved to Someday:'
                  : 'Moved to ${shortDay(day, planner.day).toLowerCase()}:',
              'Plan',
              (t) => planner.move(t.id, day),
            );
          }),
          act(Icons.folder_outlined, 'List', () async {
            final picked = await pickList(context, deps);
            if (picked == null || !mounted) return;
            _bulk(
              'Filed',
              'File',
              (t) => planner.update(t.id, {'projectId': picked.value}, 'File'),
            );
          }),
          act(Icons.delete_outline, 'Delete', () {
            _bulk('Deleted', 'Delete task', (t) => planner.delete(t.id));
          }),
        ],
      ),
    );
  }
}

/// Finished tasks by day.
class CompletedScreen extends StatelessWidget {
  const CompletedScreen({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final log = planner.log();
    return TPage(
      title: 'Completed',
      sub: 'Tap the tick to bring a task back',
      children: [
        if (log.isEmpty) const Blank('Finished tasks appear here.'),
        for (final (day, tasks) in log.take(60)) ...[
          Heading(shortDay(day, planner.day), trailing: '${tasks.length}'),
          for (final t in tasks) TaskCard(deps, t),
        ],
      ],
    );
  });
}

/// Deleted tasks, kept for 30 days.
class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final trash = planner.trash();
    return TPage(
      title: 'Trash',
      sub: 'Kept for 30 days',
      footer: trash.isEmpty
          ? null
          : OutlinedButton(
              onPressed: () async {
                if (await confirm(
                  context,
                  'Delete for good?',
                  body: 'This cannot be undone.',
                  yes: 'Delete',
                )) {
                  planner.emptyOldTrash(all: true);
                }
              },
              child: const Text('Empty trash'),
            ),
      children: [
        if (trash.isEmpty) const Blank('Nothing here.'),
        if (trash.isNotEmpty)
          Group([
            for (final t in trash)
              Line(
                t.title,
                icon: Icons.delete_outline,
                value: 'Recover',
                trailing: const SizedBox(),
                onTap: () => planner.recover(t.id),
              ),
          ]),
      ],
    );
  });
}
