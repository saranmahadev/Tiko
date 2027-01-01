import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/planner.dart';
import '../domain/day.dart';
import '../domain/task.dart';
import '../ui/common.dart';
import '../ui/kit.dart';
import 'notes_view.dart';
import 'pickers.dart';
import 'task_card.dart';

/// One task, read and changed in the same place.
class TaskScreen extends StatefulWidget {
  const TaskScreen({super.key, required this.deps, required this.id});

  final Deps deps;
  final String id;

  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  late final _title = TextEditingController(
    text: widget.deps.planner.task(widget.id)?.title,
  );
  final _focus = FocusNode();

  Deps get deps => widget.deps;
  Planner get planner => deps.planner;
  String get id => widget.id;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _rename();
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// An emptied title goes back to what it was.
  void _rename() {
    final t = planner.task(id);
    if (t == null) return;
    final typed = _title.text.trim();
    if (typed.isEmpty) {
      _title.text = t.title;
    } else if (typed != t.title) {
      planner.rename(id, typed);
    }
  }

  Future<void> _when(Task t) async {
    final picked = await pickWhen(
      context,
      planner.today,
      current: t.date,
      title: 'When',
    );
    if (picked != null) planner.move(id, picked.value);
  }

  Future<void> _remind(Task t) async {
    final picked = await pickReminder(
      context,
      deps,
      t.date ?? planner.today,
      current: t.remindAt,
    );
    if (picked == null) return;
    planner.setReminder(id, picked.value);
    if (picked.value != null && mounted) await askToRing(context, deps);
  }

  Future<void> _notes(Task t) async {
    var text = t.notes;
    final saved = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Guard(
        dirty: () => text.trim() != t.notes.trim(),
        child: AlertDialog(
          title: const Text('Notes'),
          content: TextFormField(
            key: const Key('notes'),
            initialValue: t.notes,
            autofocus: true,
            minLines: 4,
            maxLines: 10,
            onChanged: (v) => text = v,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, text.trim()),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved != null) planner.setNotes(id, saved);
  }

  Future<void> _attach() async {
    final picked = await fileAction(context, deps.device.pickFile);
    if (picked == null || !mounted) return;
    if (picked.$2.length > Planner.maxAttachment) {
      say(context, 'Attachments can be up to 10 MB.');
      return;
    }
    if (!planner.roomFor(picked.$2.length)) {
      say(context, 'No room: attachments can total up to 50 MB.');
      return;
    }
    planner.attach(id, picked.$1, picked.$2);
  }

  Future<void> _step() async {
    final title = await askText(context, 'New step');
    if (title == null || title.isEmpty) return;
    planner.add(title, parentId: id, listId: planner.task(id)?.listId);
  }

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final t = planner.task(id);
    if (t == null || t.deleted) {
      return const TPage(
        title: 'Task',
        children: [Blank('This task was deleted.')],
      );
    }
    if (!_focus.hasFocus && _title.text != t.title) _title.text = t.title;
    final text = Theme.of(context).textTheme;
    final today = planner.today;
    final steps = planner.steps(id);
    final at = t.remindAt;
    final late = !t.done && (t.date?.isBefore(today) ?? false);

    return TPage(
      title: 'Task',
      actions: [
        RoundButton(
          Icons.delete_outline,
          'Delete task',
          onTap: () {
            deleteTask(context, deps, t);
            Navigator.pop(context);
          },
        ),
      ],
      footer: FilledButton.icon(
        key: const Key('mark-done'),
        onPressed: () {
          _focus.unfocus();
          final wasDone = t.done;
          finish(context, deps, t, !wasDone);
          if (!wasDone) Navigator.pop(context);
        },
        icon: Icon(t.done ? Icons.undo : Icons.check),
        label: Text(t.done ? 'Not done yet' : 'Mark as done'),
      ),
      children: [
        TCard(
          child: TextField(
            key: const Key('title'),
            controller: _title,
            focusNode: _focus,
            maxLines: null,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.sentences,
            style: text.titleLarge,
            onSubmitted: (_) => _rename(),
            decoration: const InputDecoration(
              filled: false,
              isDense: true,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              helperText: 'Tap the title to change it',
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
        Group([
          Line(
            'When',
            icon: Icons.calendar_today_outlined,
            value: t.someday
                ? 'Someday'
                : t.date == null
                ? 'No date'
                : late
                ? 'Late: ${shortDay(t.date!, today)}'
                : shortDay(t.date!, today),
            onTap: () => _when(t),
          ),
          Line(
            'Remind me',
            icon: Icons.notifications_none,
            value: at == null ? 'Off' : clockText(at),
            onTap: () => _remind(t),
          ),
          Line(
            'Repeat',
            icon: Icons.repeat,
            value: t.repeat?.label ?? 'Never',
            onTap: () async {
              final picked = await pickRepeat(
                context,
                t.date ?? today,
                current: t.repeat,
              );
              if (picked != null) planner.setRepeat(id, picked.value);
            },
          ),
          Line(
            'List',
            icon: Icons.folder_outlined,
            value: planner.list(t.listId)?.name ?? 'Inbox',
            onTap: () async {
              final picked = await pickList(context, deps, current: t.listId);
              if (picked != null) planner.file(id, picked.value);
            },
          ),
          Line(
            'Priority',
            icon: Icons.flag_outlined,
            value: priorityNames[t.priority],
            onTap: () async {
              final picked = await pickPriority(context, current: t.priority);
              if (picked != null) planner.setPriority(id, picked.value);
            },
          ),
        ]),
        TCard(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
                child: Row(
                  children: [
                    Expanded(child: Text('Steps', style: text.titleMedium)),
                    if (steps.isNotEmpty)
                      Text(
                        '${steps.where((s) => s.done).length} of '
                        '${steps.length}',
                        style: text.bodySmall,
                      ),
                  ],
                ),
              ),
              for (final k in steps)
                Row(
                  children: [
                    Tick(
                      key: Key('check-${k.title}'),
                      done: k.done,
                      square: true,
                      size: 24,
                      label: 'Done ${k.title}',
                      onChanged: (v) =>
                          v ? planner.complete(k.id) : planner.reopen(k.id),
                    ),
                    Expanded(
                      child: Text(
                        k.title,
                        style: text.bodyLarge!.copyWith(
                          decoration: k.done
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove step ${k.title}',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => deleteTask(context, deps, k),
                    ),
                  ],
                ),
              TextButton.icon(
                key: const Key('add-step'),
                onPressed: _step,
                icon: const Icon(Icons.add),
                label: const Text('Add a step'),
              ),
            ],
          ),
        ),
        if (t.notes.isNotEmpty)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NotesView(
                  t.notes,
                  onChanged: (v) => planner.setNotes(id, v),
                  onLink: deps.device.openLink,
                ),
                TextButton.icon(
                  onPressed: () => _notes(t),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit notes'),
                ),
              ],
            ),
          ),
        Group([
          if (t.notes.isEmpty)
            Line('Add notes', icon: Icons.notes, onTap: () => _notes(t)),
          for (final (id: fid, :name, :size) in planner.attachments(id))
            Line(
              name,
              icon: Icons.attach_file,
              hint: '${(size / 1024).ceil()} KB · tap to save a copy',
              onTap: () async {
                final data = deps.store.db.blob(fid);
                if (data != null) {
                  await fileAction(
                    context,
                    () => deps.device.saveFile(name, data),
                  );
                }
              },
              trailing: IconButton(
                tooltip: 'Remove $name',
                icon: const Icon(Icons.close),
                onPressed: () {
                  planner.removeAttachment(fid);
                  undoBar(context, deps, 'File removed');
                },
              ),
            ),
          Line('Attach a file', icon: Icons.upload_file, onTap: _attach),
        ]),
        if (t.repeat != null && !t.done)
          Text(
            'Marking it done moves it to the next date.',
            textAlign: TextAlign.center,
            style: text.bodySmall!.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  });
}
