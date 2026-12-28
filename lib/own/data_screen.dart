import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../domain/cue.dart';
import '../app/deps.dart';
import '../data/backup.dart';
import '../data/transfer.dart';
import '../data/vault.dart';
import '../ui/common.dart';

/// Backup, export, import and delete.
class DataScreen extends StatelessWidget {
  const DataScreen({super.key, required this.deps});

  final Deps deps;

  Future<void> _backup(BuildContext context) async {
    final pass = await askText(
      context,
      'Passphrase, 8 characters or more. It cannot be recovered.',
      obscure: true,
    );
    if (pass == null || !context.mounted) return;
    if (pass.length < 8) {
      say(context, 'Use at least 8 characters.');
      return;
    }
    final again = await askText(context, 'Type it again', obscure: true);
    if (again == null || !context.mounted) return;
    if (again != pass) {
      say(context, 'The passphrases did not match. Nothing was saved.');
      return;
    }
    final file = await makeBackup(deps.store, pass, rounds: deps.pinRounds);
    if (!context.mounted) return;
    final saved = await fileAction(
      context,
      () => deps.device.saveFile('tiko.backup', file),
    );
    if (saved != true) return;
    deps.store.setSetting(
      'lastBackup',
      '${deps.store.clock().millisecondsSinceEpoch}',
    );
    if (context.mounted) say(context, 'Backup saved');
  }

  Future<void> _restore(BuildContext context) async {
    final file = await fileAction(context, deps.device.openFile);
    if (file == null || !context.mounted) return;
    final pass = await askText(context, 'Passphrase', obscure: true);
    if (pass == null) return;
    try {
      final backup = await readBackup(file, pass);
      if (!context.mounted) return;
      final here = deps.planner.tasks().length;
      final there = (backup.docs['task'] ?? const [])
          .where((t) => t['deletedAt'] == null)
          .length;
      if (!await confirm(
        context,
        'Replace $here task${here == 1 ? '' : 's'} here with $there from '
        'the backup?',
        body: deps.snapshots == null
            ? 'What is here now will be gone.'
            : 'What is here now is kept under Daily snapshots.',
        yes: 'Replace',
      )) {
        return;
      }
      await deps.snapshots?.keepCurrent();
      applyBackup(deps.store, backup);
      if (context.mounted) say(context, 'Restored');
    } on BackupError catch (e) {
      deps.cues.play(Cue.error);
      if (context.mounted) say(context, e.message);
    }
  }

  Future<void> _import(BuildContext context) async {
    final file = await fileAction(context, deps.device.openFile);
    if (file == null || !context.mounted) return;
    var drafts = <Draft>[];
    try {
      drafts = parseImport(utf8.decode(file));
    } on FormatException {
      // Not text.
    }
    if (drafts.isEmpty) {
      say(
        context,
        'No tasks found in that file. To bring back a backup, use Restore.',
      );
      return;
    }
    await push(context, ImportPreview(deps: deps, drafts: drafts));
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: 'Your data',
    children: [
      const Text('Everything stays on this phone until you save a file.'),
      const Section('Backup'),
      Link('Save encrypted backup', onTap: () => _backup(context)),
      Link(
        'Restore from backup',
        subtitle: 'Replaces what is here',
        onTap: () => _restore(context),
      ),
      if (deps.snapshots case final snapshots?) ...[
        Link(
          'Daily snapshots',
          subtitle: 'The last seven days, kept on this phone only',
          onTap: () => push(context, SnapshotList(snapshots: snapshots)),
        ),
      ],
      const Section('Export'),
      for (final f in Format.values)
        Link(
          f.label,
          subtitle: 'Not encrypted',
          onTap: () async {
            final saved = await fileAction(
              context,
              () => deps.device.saveFile(
                f.file,
                utf8.encode(exportAs(deps.planner, f)),
              ),
            );
            if (context.mounted && saved == true) {
              say(context, 'Saved ${f.file}');
            }
          },
        ),
      const Section('Import'),
      Link(
        'Import tasks',
        subtitle: 'Todoist, TickTick, Microsoft To Do, ICS or a plain list',
        onTap: () => _import(context),
      ),
      const Section('Delete'),
      Link(
        'Delete everything',
        onTap: () async {
          final word = await askText(context, 'Type DELETE to erase all data');
          if (word == null || !context.mounted) return;
          if (word.toUpperCase() != 'DELETE') {
            say(context, 'Nothing was deleted.');
            return;
          }
          deps.store.replaceAll({});
          await deps.snapshots?.clear();
          await deps.device.setSecure(false);
          if (context.mounted) {
            Navigator.of(context).popUntil((r) => r.isFirst);
          }
        },
      ),
    ],
  );
}

class ImportPreview extends StatelessWidget {
  const ImportPreview({super.key, required this.deps, required this.drafts});

  final Deps deps;
  final List<Draft> drafts;

  @override
  Widget build(BuildContext context) => Screen(
    title: 'Import ${drafts.length} tasks',
    footer: FilledButton(
      onPressed: () {
        applyImport(deps.planner, drafts);
        Navigator.pop(context);
        undoBar(context, deps, 'Imported ${drafts.length} tasks');
      },
      child: const Text('Import'),
    ),
    children: [
      for (final d in drafts.take(100))
        ListTile(
          contentPadding: EdgeInsets.only(left: d.child ? 24 : 0),
          title: Text(d.title),
          subtitle: Text(d.list.isEmpty ? 'Inbox' : d.list),
        ),
      if (drafts.length > 100) Empty('and ${drafts.length - 100} more'),
    ],
  );
}

class SnapshotList extends StatelessWidget {
  const SnapshotList({super.key, required this.snapshots});

  final Snapshots snapshots;

  @override
  Widget build(BuildContext context) => Screen(
    title: 'Daily snapshots',
    children: [
      const Text(
        'Restoring replaces what is here with that day. Uninstalling Tiko '
        'removes snapshots, so also save a backup.',
      ),
      FutureBuilder<List<String>>(
        future: snapshots.list(),
        builder: (context, found) => Column(
          children: [
            if (found.data?.isEmpty ?? false) const Empty('None yet.'),
            for (final name in found.data ?? const <String>[])
              Link(
                name == Snapshots.beforeRestore
                    ? 'Before the last restore'
                    : name.replaceAll(RegExp(r'snapshot-|\.tiko'), ''),
                value: 'Restore',
                onTap: () async {
                  if (!await confirm(
                    context,
                    'Replace everything with this snapshot?',
                    body: 'What is here now is kept first.',
                    yes: 'Replace',
                  )) {
                    return;
                  }
                  await snapshots.restore(name);
                  if (context.mounted) say(context, 'Restored');
                },
              ),
          ],
        ),
      ),
    ],
  );
}
