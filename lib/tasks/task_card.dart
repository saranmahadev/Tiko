import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/day.dart';
import '../domain/task.dart';
import '../ui/common.dart';
import '../ui/kit.dart';
import 'task_screen.dart';

const priorityNames = {0: 'None', 1: 'High', 2: 'Medium', 3: 'Low'};

/// Finishes or reopens a task and says what happened.
void finish(BuildContext context, Deps deps, Task task, bool done) {
  final planner = deps.planner;
  if (!done) {
    planner.reopen(task.id);
    return;
  }
  planner.complete(task.id);
  var message = 'Done: ${task.title}';
  final after = planner.task(task.id);
  final next = after?.date;
  if (task.repeat != null && after != null && !after.done && next != null) {
    message = 'Done. Next: ${shortDay(next, planner.today)}';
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
        : 'Moved to ${shortDay(day, deps.planner.today).toLowerCase()}',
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
  final today = planner.today;
  final date = t.date;
  final late = !t.done && (date?.isBefore(today) ?? false);
  final (done, total) = planner.progress(t.id);
  final list = showList ? planner.list(t.listId) : null;
  return [
    if (showDay && date != null && !late)
      (Icons.calendar_today_outlined, shortDay(date, today)),
    if (late) (Icons.error_outline, 'Late: was for ${shortDay(date!, today)}'),
    if (t.remindAt != null) (Icons.notifications_none, clockText(t.remindAt!)),
    if (t.repeat != null) (Icons.repeat, t.repeat!.label),
    if (total > 0) (Icons.checklist, '$done of $total'),
    if (list != null) (Icons.folder_outlined, list.name),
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
                      decoration: task.done ? TextDecoration.lineThrough : null,
                      color: task.done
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
      child: choosing || task.done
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
                  moveTask(context, deps, task, addDays(deps.planner.today, 1));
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
