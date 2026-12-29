import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/backup.dart';
import '../data/transfer.dart';
import '../data/vault.dart';
import '../design/theme.dart';
import '../domain/day.dart';
import '../domain/edit.dart';
import '../ui/common.dart';
import '../ui/kit.dart';

const _noRoom =
    'The phone is too full to keep a copy first, so nothing was changed.';

/// Backup, export, import and delete.
class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key, required this.deps});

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
    final file = await busy(
      context,
      'Locking your backup',
      makeBackup(deps.store, pass, rounds: deps.backupRounds),
    );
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
    if (pass == null || !context.mounted) return;
    try {
      final backup = await busy(
        context,
        'Opening your backup',
        readBackup(file, pass),
      );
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
      if (!context.mounted) return;
      await busy(context, 'Restoring', () async {
        await deps.snapshots?.keepCurrent();
        applyBackup(deps.store, backup);
      }());
      if (!context.mounted) return;
      say(context, 'Restored');
      if (deps.planner.tasks().any((t) => !t.done && t.remindAt != null)) {
        await askToRing(context, deps);
      }
    } on BackupError catch (e) {
      deps.cues.play(Cue.error);
      if (context.mounted) say(context, e.message);
    } on FileSystemException {
      deps.cues.play(Cue.error);
      if (context.mounted) say(context, _noRoom);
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

  Future<void> _export(BuildContext context) async {
    final format = await openSheet<Format>(
      context,
      'Export, not encrypted',
      (sheet) => [
        for (final f in Format.values)
          Option(
            f.label,
            icon: Icons.download_outlined,
            onTap: () => Navigator.pop(sheet, f),
          ),
      ],
    );
    if (format == null || !context.mounted) return;
    final saved = await fileAction(
      context,
      () => deps.device.saveFile(
        format.file,
        utf8.encode(exportAs(deps.planner, format)),
      ),
    );
    if (context.mounted && saved == true) say(context, 'Saved ${format.file}');
  }

  Future<void> _delete(BuildContext context) async {
    final word = await askText(context, 'Type DELETE to erase all data');
    if (word == null || !context.mounted) return;
    if (word.toUpperCase() != 'DELETE') {
      say(context, 'Nothing was deleted.');
      return;
    }
    deps.store.replaceAll({});
    await deps.snapshots?.clear();
    await deps.device.setSecure(false);
    if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final text = Theme.of(context).textTheme;
    final tone = Tone.of(context);
    final last = int.tryParse(deps.store.setting('lastBackup') ?? '');
    return TPage(
      title: 'Backup',
      sub: 'Your tasks live only on this phone',
      children: [
        TCard(
          hero: true,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                last == null
                    ? 'No backup yet'
                    : 'Last backup: ${shortDay(dayOf(DateTime.fromMillisecondsSinceEpoch(last)), deps.planner.today)}',
                style: text.titleLarge!.copyWith(color: tone.onHero),
              ),
              const SizedBox(height: 6),
              Text(
                'A backup is one locked file you keep anywhere you like.',
                style: text.bodyMedium!.copyWith(color: tone.heroMuted),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                key: const Key('back-up'),
                style: FilledButton.styleFrom(
                  backgroundColor: tone.onHero,
                  foregroundColor: tone.hero,
                ),
                onPressed: () => _backup(context),
                icon: const Icon(Icons.download_outlined),
                label: const Text('Back up now'),
              ),
            ],
          ),
        ),
        Group([
          Line(
            'Restore a backup',
            icon: Icons.upload_outlined,
            hint: 'Replaces what is here',
            onTap: () => _restore(context),
          ),
          if (deps.snapshots case final snapshots?)
            Line(
              'Daily snapshots',
              icon: Icons.history,
              hint: 'The last seven days, on this phone',
              onTap: () => push(context, SnapshotList(snapshots: snapshots)),
            ),
          Line(
            'Import tasks',
            icon: Icons.playlist_add,
            hint: 'Todoist, TickTick, Microsoft To Do, ICS or a list',
            onTap: () => _import(context),
          ),
          Line(
            'Export as a file',
            icon: Icons.table_chart_outlined,
            onTap: () => _export(context),
          ),
        ]),
        const Heading('Careful'),
        Group([
          Line(
            'Delete everything',
            icon: Icons.delete_forever_outlined,
            onTap: () => _delete(context),
          ),
        ]),
      ],
    );
  });
}

class ImportPreview extends StatelessWidget {
  const ImportPreview({super.key, required this.deps, required this.drafts});

  final Deps deps;
  final List<Draft> drafts;

  @override
  Widget build(BuildContext context) => TPage(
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
      Group([
        for (final d in drafts.take(100))
          ListTile(
            contentPadding: EdgeInsets.only(left: d.child ? 32 : 16, right: 16),
            title: Text(d.title),
            subtitle: Text(d.list.isEmpty ? 'Inbox' : d.list),
          ),
      ]),
      if (drafts.length > 100) Blank('and ${drafts.length - 100} more'),
    ],
  );
}

class SnapshotList extends StatelessWidget {
  const SnapshotList({super.key, required this.snapshots});

  final Snapshots snapshots;

  @override
  Widget build(BuildContext context) => TPage(
    title: 'Daily snapshots',
    sub: 'Restoring replaces what is here',
    children: [
      FutureBuilder<List<String>>(
        future: snapshots.list(),
        builder: (context, found) => Column(
          children: [
            if (found.data?.isEmpty ?? false) const Blank('None yet.'),
            for (final name in found.data ?? const <String>[])
              TCard(
                padding: EdgeInsets.zero,
                child: Line(
                  name == Snapshots.beforeRestore
                      ? 'Before the last restore'
                      : name.replaceAll(RegExp(r'snapshot-|\.tiko'), ''),
                  icon: Icons.history,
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
                    if (!context.mounted) return;
                    try {
                      await busy(context, 'Restoring', snapshots.restore(name));
                      if (context.mounted) say(context, 'Restored');
                    } on BackupError catch (e) {
                      if (context.mounted) say(context, e.message);
                    } on FileSystemException {
                      if (context.mounted) say(context, _noRoom);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
      const Blank(
        'Uninstalling Tiko removes snapshots, so also save a backup.',
      ),
    ],
  );
}
