import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/planner.dart';
import '../domain/day.dart';
import '../domain/insight.dart';
import '../focus/focus_screen.dart';
import '../organise/templates.dart';
import '../plan/unstick.dart';
import '../ui/notes.dart';
import '../ui/common.dart';
import 'task_form.dart';

class TaskScreen extends StatelessWidget {
  const TaskScreen({super.key, required this.deps, required this.id});

  final Deps deps;
  final String id;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final t = planner.task(id);
    if (t == null || t.deletedAt != null) {
      return const Screen(
        title: 'Task',
        children: [Empty('This task was deleted.')],
      );
    }
    final kids = planner.subtasks(id);
    final (done, total) = planner.progress(id);
    final project = planner.project(t.projectId);
    final simple = deps.mode == 'simple';
    return Screen(
      title: project?.name ?? 'Inbox',
      actions: [
        IconButton(
          key: const Key('edit'),
          tooltip: 'Edit all fields',
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => push(context, TaskForm(deps: deps, id: id)),
        ),
        IconButton(
          tooltip: 'Delete task',
          icon: const Icon(Icons.delete_outline),
          onPressed: () {
            planner.delete(id);
            Navigator.pop(context);
            undoBar(context, deps, 'Moved to trash');
          },
        ),
      ],
      children: [
        TaskRow(deps, t, showDay: true, opens: false),
        if (!simple)
          OutlinedButton.icon(
            key: const Key('focus'),
            onPressed: () => push(context, FocusScreen(deps: deps, taskId: id)),
            icon: const Icon(Icons.timer_outlined),
            label: Text(
              t.spent == 0 ? 'Focus' : 'Focus · ${minutes(t.spent)} logged',
            ),
          ),
        if (t.notes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: NotesView(
              t.notes,
              onChanged: (v) => planner.update(id, {'notes': v}),
              onLink: deps.device.openLink,
            ),
          ),
        for (final MapEntry(:key, :value) in t.custom.entries)
          Text('$key: $value'),
        if (t.postponed >= 3 && !t.closed)
          Panel(
            onTap: () => push(context, Unstick(deps: deps, id: id)),
            child: Text('Moved ${t.postponed} times. Unstick it'),
          ),
        if (t.ifThen.isNotEmpty) Text('When ${t.ifThen}, I will do this.'),
        if (t.ifThen.isNotEmpty)
          Link(
            'Ring this cue at',
            value: t.cueAt == null ? 'Off' : clockText(t.cueAt!),
            onTap: () async {
              final time = await showTimePicker(
                context: context,
                initialTime: const TimeOfDay(hour: 18, minute: 0),
              );
              planner.update(id, {
                'cueAt': time == null ? null : time.hour * 60 + time.minute,
              });
            },
          ),
        if (!simple)
          TextButton.icon(
            key: const Key('if-then'),
            onPressed: () async {
              final cue = await askText(context, 'When…', initial: t.ifThen);
              if (cue != null) {
                planner.update(id, {'ifThen': cue.isEmpty ? null : cue});
              }
            },
            icon: const Icon(Icons.bolt_outlined),
            label: const Text('Add a cue: when I…'),
          ),
        Section('Steps', trailing: total == 0 ? null : '$done of $total'),
        if (total > 0)
          LinearProgressIndicator(value: done / total, minHeight: 6),
        for (final k in kids) TaskRow(deps, k),
        if (kids.isEmpty)
          if (suggestSteps(planner.tasks(), t) case final steps
              when steps.isNotEmpty)
            ActionChip(
              label: Text('Add steps like last time: ${steps.join(', ')}'),
              onPressed: () => deps.store.change('Add steps', () {
                for (final step in steps) {
                  planner.add(step, {'parentId': id, 'projectId': t.projectId});
                }
              }),
            ),
        TextButton.icon(
          onPressed: () async {
            final title = await askText(context, 'New step');
            if (title != null && title.isNotEmpty) {
              planner.add(title, {'parentId': id, 'projectId': t.projectId});
            }
          },
          icon: const Icon(Icons.add),
          label: const Text('Add step'),
        ),
        if (t.links.isNotEmpty) const Section('Linked'),
        for (final other in t.links)
          if (planner.task(other) case final linked?) TaskRow(deps, linked),
        if (planner.backlinks(id) case final back when back.isNotEmpty) ...[
          const Section('Linked from'),
          for (final other in back) TaskRow(deps, other),
        ],
        if (total > 0 || t.notes.contains('- [ ]') || t.notes.contains('- [x]'))
          TextButton.icon(
            onPressed: () {
              saveTaskTemplate(planner, id);
              say(context, 'Saved as template');
            },
            icon: const Icon(Icons.copy_all),
            label: const Text('Save as template'),
          ),
        if (!simple)
          TextButton.icon(
            onPressed: () async {
              final q = await askText(context, 'Link to a task named');
              if (q == null || q.isEmpty) return;
              final hit = planner
                  .search(q)
                  .where((x) => x.id != id)
                  .firstOrNull;
              if (hit != null) {
                planner.update(id, {
                  'links': {...t.links, hit.id}.toList(),
                }, 'Link');
              }
            },
            icon: const Icon(Icons.link),
            label: const Text('Link a task'),
          ),
        if (!simple && planner.history(id).isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            title: const Text('History'),
            children: [
              for (final h in planner.history(id).take(10))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(h['label'] as String),
                  subtitle: Text((h['before'] as Map)['title'] as String),
                  trailing: TextButton(
                    onPressed: () => planner.restore(h),
                    child: const Text('Restore'),
                  ),
                ),
            ],
          ),
        if (!simple || planner.attachments(id).isNotEmpty)
          const Section('Files'),
        for (final (fid, name, size) in planner.attachments(id))
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.attach_file),
            title: Text(name),
            subtitle: Text('${(size / 1024).ceil()} KB · tap to save a copy'),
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
                deps.store.remove('file', fid);
                undoBar(context, deps, 'File removed');
              },
            ),
          ),
        if (!simple)
          TextButton.icon(
            onPressed: () async {
              final picked = await fileAction(context, deps.device.pickFile);
              if (picked == null || !context.mounted) return;
              if (picked.$2.length > Planner.maxAttachment) {
                say(context, 'Attachments can be up to 10 MB.');
                return;
              }
              planner.attach(id, picked.$1, picked.$2);
            },
            icon: const Icon(Icons.attach_file),
            label: const Text('Attach a file'),
          ),

        const Section('Ask me again'),
        Wrap(
          spacing: 8,
          children: [
            for (final (label, choice) in const [
              ('Later today', Snooze.laterToday),
              ('Tonight', Snooze.tonight),
              ('Tomorrow morning', Snooze.tomorrow),
            ])
              ActionChip(
                label: Text(label),
                onPressed: () {
                  planner.snooze(id, choice);
                  undoBar(context, deps, 'Snoozed');
                },
              ),
            ActionChip(
              label: const Text('Pick…'),
              onPressed: () async {
                final date = await pickDay(context, planner.day);
                if (date == null || !context.mounted) return;
                final time = await showTimePicker(
                  context: context,
                  initialTime: const TimeOfDay(hour: 9, minute: 0),
                );
                if (time == null) return;
                planner.snoozeUntil(
                  id,
                  DateTime(
                    date.year,
                    date.month,
                    date.day,
                    time.hour,
                    time.minute,
                  ),
                );
              },
            ),
          ],
        ),
        const Section('Move to'),
        Wrap(
          spacing: 8,
          children: [
            for (final (label, days) in const [
              ('Today', 0),
              ('Tomorrow', 1),
              ('Next week', 7),
            ])
              ActionChip(
                label: Text(label),
                onPressed: () {
                  planner.update(id, {
                    'planned': dayKey(addDays(planner.day, days)),
                    'loose': null,
                    'someday': null,
                  }, 'Plan');
                },
              ),
            ActionChip(
              label: const Text('Someday'),
              onPressed: () => planner.update(id, {
                'someday': true,
                'planned': null,
              }, 'Park'),
            ),
            if (t.repeat != null)
              ActionChip(
                label: const Text('Skip once'),
                onPressed: () => planner.skip(id),
              ),
          ],
        ),
      ],
    );
  });
}
