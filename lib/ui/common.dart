import 'package:material_ui/material_ui.dart';

import '../platform/device.dart';
import '../app/cues.dart';
import '../app/deps.dart';
import '../data/keys.dart';
import '../domain/day.dart';
import '../domain/insight.dart';
import '../domain/task.dart';
import '../tasks/task_screen.dart';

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

/// Ticks a task off and says what happened, including when it comes back.
void finish(BuildContext context, Deps deps, Task task, bool done) {
  final planner = deps.planner;
  planner.complete(task.id, done: done);
  if (!done) return;
  var message = 'Done: ${task.title}';
  final after = planner.task(task.id);
  final next = after?.planned ?? after?.deadline;
  if (task.repeat != null && after != null && !after.done && next != null) {
    message = 'Done. Next: ${shortDay(next, planner.day)}';
  } else if (deps.store.setting('rewards') == 'yes') {
    message = rewardFor(planner) ?? message;
  }
  undoBar(context, deps, message);
}

void say(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..removeCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

/// Rebuilds whenever the data changes.
class Watch extends StatelessWidget {
  const Watch(this.deps, this.builder, {super.key});

  final Deps deps;
  final Widget Function(BuildContext) builder;

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: deps.store, builder: (c, _) => builder(c));
}

/// A screen with a title and a scrolling column.
class Screen extends StatelessWidget {
  const Screen({
    super.key,
    required this.title,
    required this.children,
    this.actions = const [],
    this.footer,
  });

  final String title;
  final List<Widget> children;
  final List<Widget> actions;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      // Shrinks a long title rather than cutting it off.
      title: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
      actions: actions,
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      children: children,
    ),
    bottomNavigationBar: footer == null
        ? null
        : SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: footer,
            ),
          ),
  );
}

class Section extends StatelessWidget {
  const Section(this.label, {super.key, this.trailing});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall!;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Semantics(header: true, child: Text(label, style: style)),
          ),
          if (trailing != null) Text(trailing!, style: style),
        ],
      ),
    );
  }
}

/// Single-choice chips; tapping the chosen one again clears it if [onClear].
class Choices<T> extends StatelessWidget {
  const Choices({
    super.key,
    required this.options,
    required this.value,
    required this.onSelected,
    this.clearable = false,
  });

  final Map<T, String> options;
  final T? value;
  final ValueChanged<T?> onSelected;
  final bool clearable;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      for (final MapEntry(key: k, value: label) in options.entries)
        ChoiceChip(
          label: Text(label),
          selected: value == k,
          onSelected: (on) {
            Cues.tick(context);
            if (on) onSelected(k);
            if (!on && clearable) onSelected(null);
          },
        ),
    ],
  );
}

Map<String, String> same(List<String> labels) => {for (final l in labels) l: l};

class Empty extends StatelessWidget {
  const Empty(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}

/// A tinted box.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.onTap, this.dark = false});

  final Widget child;
  final VoidCallback? onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: dark ? s.primary : s.surfaceContainerLow,
        // In the dark theme the fill matches the page, so outline it.
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: s.surfaceContainerLow == s.surface && !dark
              ? BorderSide(color: s.outlineVariant)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: DefaultTextStyle.merge(
              style: dark ? TextStyle(color: s.onPrimary) : null,
              child: SizedBox(width: double.infinity, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class Link extends StatelessWidget {
  const Link(
    this.label, {
    super.key,
    required this.onTap,
    this.value,
    this.subtitle,
    this.icon,
  });

  final String label;
  final String? value;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: icon == null ? null : Icon(icon),
    title: Text(label),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing: value == null
        ? const Icon(Icons.chevron_right)
        : Text(value!, style: Theme.of(context).textTheme.bodySmall),
    onTap: onTap,
  );
}

/// Priority as bars, never colour alone.
class PriorityBars extends StatelessWidget {
  const PriorityBars(this.priority, {super.key});

  final int priority;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Priority $priority',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 3,
              height: 5 + 3.0 * i,
              margin: const EdgeInsets.only(left: 2),
              color: i < 4 - priority ? s.onSurface : s.outlineVariant,
            ),
        ],
      ),
    );
  }
}

String taskMeta(Task t, DateTime today, {bool showDay = false}) => [
  if (showDay && t.planned != null) shortDay(t.planned!, today),
  if (t.at != null) clockText(t.at!),
  if (t.deadline != null)
    t.deadline!.isBefore(today) && !t.done
        ? 'Late: was due ${shortDay(t.deadline!, today)}'
        : 'Deadline ${shortDay(t.deadline!, today)}',
  if (t.estimate != null) minutes(t.estimate!),
  if (t.repeat != null) t.repeat!.label,
  if (t.waitingFor.isNotEmpty) 'Waiting: ${t.waitingFor}',
  ...t.tags.map((x) => '#$x'),
].join(' · ');

/// One task: tick to finish, tap to open, swipe to plan or snooze.
class TaskRow extends StatelessWidget {
  const TaskRow(
    this.deps,
    this.task, {
    super.key,
    this.showDay = false,
    this.opens = true,
  });

  final Deps deps;
  final Task task;
  final bool showDay;

  /// False on the task's own screen.
  final bool opens;

  @override
  Widget build(BuildContext context) {
    final planner = deps.planner;
    final meta = taskMeta(task, planner.day, showDay: showDay);
    final blocked = !task.closed && !planner.available(task);
    final right = deps.store.setting('swipe.right') ?? 'today';
    final left = deps.store.setting('swipe.left') ?? 'tomorrow';
    return Dismissible(
      key: ValueKey('row-${task.id}'),
      background: _Swipe(swipeActions[right]!, Alignment.centerLeft),
      secondaryBackground: _Swipe(swipeActions[left]!, Alignment.centerRight),
      confirmDismiss: (direction) async {
        swipe(
          context,
          deps,
          task,
          direction == DismissDirection.startToEnd ? right : left,
        );
        return false;
      },
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        horizontalTitleGap: 6,
        leading: task.event
            ? const SizedBox(
                width: 48,
                child: Icon(Icons.event, semanticLabel: 'Event'),
              )
            : Checkbox(
                key: Key('check-${task.title}'),
                semanticLabel: 'Done ${task.title}',
                value: task.done,
                onChanged: (v) => finish(context, deps, task, v!),
              ),
        title: Text(
          task.title,
          maxLines: opens ? 3 : null,
          overflow: opens ? TextOverflow.ellipsis : null,
          style: task.closed
              ? TextStyle(
                  decoration: TextDecoration.lineThrough,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                )
              : null,
        ),
        subtitle: meta.isEmpty ? null : Text(meta),
        trailing: blocked && task.blockedBy.isNotEmpty
            ? const Icon(Icons.lock_outline, semanticLabel: 'Blocked')
            : task.priority > 0
            ? PriorityBars(task.priority)
            : null,
        onTap: opens
            ? () => push(context, TaskScreen(deps: deps, id: task.id))
            : null,
      ),
    );
  }
}

/// What a swipe was set to do.
void swipe(BuildContext context, Deps deps, Task task, String action) {
  final planner = deps.planner;
  DateTime? move;
  switch (action) {
    case 'today':
      move = planner.day;
    case 'tomorrow':
      move = addDays(planner.day, 1);
    case 'snooze':
      move = addDays(planner.day, 8 - planner.day.weekday);
    case 'done':
      finish(context, deps, task, !task.done);
    case 'delete':
      planner.delete(task.id);
      undoBar(context, deps, 'Moved to trash');
    case 'someday':
      planner.update(task.id, {'someday': true, 'planned': null}, 'Park');
      undoBar(context, deps, 'Parked in Someday');
  }
  if (move != null) {
    planner.update(task.id, {
      'planned': dayKey(move),
      'loose': null,
      'someday': null,
    }, 'Plan');
    undoBar(context, deps, 'Planned ${shortDay(move, planner.day)}');
  }
}

class _Swipe extends StatelessWidget {
  const _Swipe(this.label, this.alignment);

  final String label;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Container(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    alignment: alignment,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Text(label),
  );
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
