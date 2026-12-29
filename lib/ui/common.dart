import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/day.dart';
import '../domain/task.dart';
import '../platform/device.dart';
import '../tasks/task_screen.dart';
import 'kit.dart';

Future<T?> push<T>(BuildContext context, Widget screen) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => screen));

/// Says what happened and offers to take it back.
void undoBar(BuildContext context, Deps deps, String message) {
  final token = deps.store.undoToken;
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        persist: false,
        action: token == null
            ? null
            : SnackBarAction(
                label: 'Undo',
                onPressed: () {
                  if (identical(deps.store.undoToken, token)) {
                    deps.store.undo();
                    return;
                  }
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Not undone: other things changed since.'),
                    ),
                  );
                },
              ),
      ),
    );
}

void say(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..removeCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

/// Asks before something that cannot be taken back.
Future<bool> confirm(
  BuildContext context,
  String title, {
  String? body,
  required String yes,
  String no = 'Cancel',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: body == null ? null : Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(no),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(yes),
          ),
        ],
      ),
    ) ??
    false;

/// Asks for one line of text.
Future<String?> askText(
  BuildContext context,
  String title, {
  String initial = '',
  bool obscure = false,
}) async {
  var text = initial;
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        key: const Key('ask'),
        initialValue: initial,
        autofocus: true,
        obscureText: obscure,
        onChanged: (v) => text = v,
        onFieldSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, text.trim()),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

/// Runs a file action; if the phone cannot, says why and returns null.
Future<T?> fileAction<T>(BuildContext context, Future<T> Function() run) async {
  try {
    return await run();
  } on DeviceError catch (e) {
    if (context.mounted) say(context, e.message);
    return null;
  }
}

/// Going back asks first when there is something to lose.
class Guard extends StatelessWidget {
  const Guard({super.key, required this.dirty, required this.child});

  final bool Function() dirty;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (popped, _) async {
      if (popped) return;
      final navigator = Navigator.of(context);
      if (!dirty() ||
          await confirm(
            context,
            'Discard what you typed?',
            yes: 'Discard',
            no: 'Keep editing',
          )) {
        navigator.pop();
      }
    },
    child: child,
  );
}

/// Rebuilds whenever the data changes.
class Watch extends StatelessWidget {
  const Watch(this.deps, this.builder, {super.key});

  final Deps deps;
  final Widget Function(BuildContext) builder;

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: deps.store, builder: (c, _) => builder(c));
}

Future<DateTime?> pickDay(
  BuildContext context,
  DateTime initial, {
  DateTime? first,
}) => showDatePicker(
  context: context,
  initialDate: initial,
  firstDate: first ?? DateTime(initial.year - 2),
  lastDate: DateTime(initial.year + 10),
);

const priorityNames = {0: 'None', 1: 'High', 2: 'Medium', 3: 'Low', 4: 'Low'};

/// Icons a list can carry.
const listIcons = {
  'folder': Icons.folder_outlined,
  'bolt': Icons.bolt_outlined,
  'flame': Icons.local_fire_department_outlined,
  'flag': Icons.flag_outlined,
  'bag': Icons.shopping_bag_outlined,
  'book': Icons.menu_book_outlined,
};

/// Finishes or reopens a task and says what happened.
void finish(BuildContext context, Deps deps, Task task, bool done) {
  final planner = deps.planner;
  planner.complete(task.id, done: done);
  if (!done) return;
  var message = 'Done: ${task.title}';
  final after = planner.task(task.id);
  final next = after?.planned ?? after?.deadline;
  if (task.repeat != null && after != null && !after.done && next != null) {
    message = 'Done. Next: ${shortDay(next, planner.day)}';
  }
  undoBar(context, deps, message);
}

/// Sets the day of a task; null means someday.
void moveTask(BuildContext context, Deps deps, Task task, DateTime? day) {
  deps.planner.move(task.id, day);
  undoBar(
    context,
    deps,
    day == null
        ? 'Moved to Someday'
        : 'Moved to ${shortDay(day, deps.planner.day).toLowerCase()}',
  );
}

void deleteTask(BuildContext context, Deps deps, Task task) {
  deps.planner.delete(task.id);
  undoBar(context, deps, 'Moved to trash');
}

/// What a task card says under its title.
List<(IconData, String)> taskMeta(
  Deps deps,
  Task t, {
  bool showDay = false,
  bool showList = true,
}) {
  final planner = deps.planner;
  final today = planner.day;
  final when = t.when;
  final late = !t.closed && (t.deadline?.isBefore(today) ?? false);
  final (done, total) = planner.progress(t.id);
  final project = showList ? planner.project(t.projectId) : null;
  return [
    if (showDay && when != null && !late)
      (Icons.calendar_today_outlined, shortDay(when, today)),
    if (late)
      (Icons.error_outline, 'Late: was due ${shortDay(t.deadline!, today)}'),
    if (t.at != null) (Icons.schedule, clockText(t.at!)),
    if (t.reminders.isNotEmpty) (Icons.notifications_none, 'Reminder'),
    if (t.repeat != null) (Icons.repeat, t.repeat!.label),
    if (total > 0) (Icons.checklist, '$done of $total'),
    if (project != null) (Icons.folder_outlined, project.name),
  ];
}

class MetaLine extends StatelessWidget {
  const MetaLine(this.items, {super.key});

  final List<(IconData, String)> items;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall!;
    return Wrap(
      spacing: 10,
      runSpacing: 2,
      children: [
        for (final (icon, label) in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: style.color),
              const SizedBox(width: 4),
              Flexible(child: Text(label, style: style)),
            ],
          ),
      ],
    );
  }
}

/// Priority as bars, never colour alone.
class PriorityBars extends StatelessWidget {
  const PriorityBars(this.priority, {super.key});

  final int priority;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Semantics(
      label: '${priorityNames[priority]} priority',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 3,
              height: 6 + 4.0 * i,
              margin: const EdgeInsets.only(left: 3),
              color: i < 4 - priority ? s.onSurface : s.outlineVariant,
            ),
        ],
      ),
    );
  }
}

/// One task: tick to finish, tap to open, swipe right to finish and left to
/// move to tomorrow.
class TaskCard extends StatelessWidget {
  const TaskCard(
    this.deps,
    this.task, {
    super.key,
    this.showDay = false,
    this.showList = true,
    this.onLongPress,
    this.selected,
    this.onSelect,
  });

  final Deps deps;
  final Task task;
  final bool showDay;
  final bool showList;
  final VoidCallback? onLongPress;

  /// Not null while several tasks are being chosen.
  final bool? selected;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    final meta = taskMeta(deps, task, showDay: showDay, showList: showList);
    final choosing = selected != null;
    final card = TCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.fromLTRB(6, 8, 16, 8),
      selected: selected ?? false,
      onTap: choosing
          ? onSelect
          : () => push(context, TaskScreen(deps: deps, id: task.id)),
      onLongPress: onLongPress,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 50),
        child: Row(
          children: [
            Tick(
              key: Key('check-${task.title}'),
              done: choosing ? selected! : task.done,
              square: choosing,
              label: '${choosing ? 'Select' : 'Done'} ${task.title}',
              onChanged: choosing
                  ? (_) => onSelect!()
                  : (v) => finish(context, deps, task, v),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium!.copyWith(
                      decoration: task.closed
                          ? TextDecoration.lineThrough
                          : null,
                      color: task.closed
                          ? Theme.of(context).colorScheme.onSurfaceVariant
                          : null,
                    ),
                  ),
                  if (meta.isNotEmpty) MetaLine(meta),
                ],
              ),
            ),
            if (task.priority > 0) ...[
              const SizedBox(width: 8),
              PriorityBars(task.priority),
            ],
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: choosing || task.closed
          ? card
          : Dismissible(
              key: ValueKey('row-${task.id}'),
              background: const _Swipe(
                Icons.check,
                'Done',
                Alignment.centerLeft,
              ),
              secondaryBackground: const _Swipe(
                Icons.arrow_forward,
                'Tomorrow',
                Alignment.centerRight,
              ),
              confirmDismiss: (direction) async {
                if (direction == DismissDirection.startToEnd) {
                  finish(context, deps, task, true);
                } else {
                  moveTask(context, deps, task, addDays(deps.planner.day, 1));
                }
                return false;
              },
              child: card,
            ),
    );
  }
}

class _Swipe extends StatelessWidget {
  const _Swipe(this.icon, this.label, this.alignment);

  final IconData icon;
  final String label;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: s.primary,
        borderRadius: BorderRadius.circular(18),
      ),
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: s.onPrimary, size: 20),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: s.onPrimary)),
        ],
      ),
    );
  }
}
