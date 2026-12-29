import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/backup.dart';
import 'package:tiko/data/vault.dart';

import '../support/harness.dart';

/// A phone with no room left.
class _FullVault extends MemoryVault {
  @override
  Future<void> write(String name, Uint8List bytes) =>
      throw const FileSystemException('No space left');
}

Future<void> yourData(WidgetTester t) async {
  await tapAndSettle(t, tip('Settings'));
  await tapAndSettle(t, text('Backup and restore'));
}

Future<void> answer(WidgetTester t, String s) async {
  await t.enterText(key('ask'), s);
  await tapAndSettle(t, text('OK'));
}

void main() {
  late Harness h;
  setUp(() => h = Harness());

  testWidgets('DTA-2 the passphrase is typed twice', (t) async {
    h.planner.add('A');
    await h.start(t);
    await yourData(t);
    await tapAndSettle(t, text('Back up now'));
    await answer(t, 'horse staple');
    await answer(t, 'horse stable');
    expect(has('did not match'), findsOneWidget);
    expect(h.device.saved, isEmpty);
  });

  testWidgets('DTA-2 restore asks and keeps a copy', (t) async {
    final snapshots = Snapshots(h.store, MemoryVault(), 'device key');
    h.useSnapshots(snapshots);
    h.planner.add('Original');
    await h.start(t);
    await yourData(t);
    await tapAndSettle(t, text('Back up now'));
    await answer(t, 'horse staple');
    await answer(t, 'horse staple');
    h.planner.add('Added later');
    h.device.picked = h.device.saved.values.last;
    Future<void> restore() async {
      await tapAndSettle(t, text('Restore a backup'));
      await answer(t, 'horse staple');
    }

    await restore();
    expect(has('Replace 2 tasks here with 1'), findsOneWidget);
    await tapAndSettle(t, text('Cancel'));
    expect(h.planner.tasks(), hasLength(2));
    await restore();
    await tapAndSettle(t, text('Replace'));
    expect(h.planner.tasks().map((x) => x.title), ['Original']);
    expect(await snapshots.list(), contains(Snapshots.beforeRestore));
    await snapshots.restore(Snapshots.beforeRestore);
    expect(h.planner.tasks(), hasLength(2));
  });

  testWidgets('DTA-4 a file is previewed before it is added', (t) async {
    h.device.picked = Uint8List.fromList('Milk\nEggs\n'.codeUnits);
    await h.start(t);
    await yourData(t);
    await tapAndSettle(t, text('Import tasks'));
    expect(h.planner.tasks(), isEmpty);
    await tapAndSettle(t, find.widgetWithText(FilledButton, 'Import'));
    expect(h.planner.tasks(), hasLength(2));
  });

  testWidgets('DTA-5 delete everything asks for the word', (t) async {
    h.planner.add('Old');
    await h.start(t);
    await yourData(t);
    await tapAndSettle(t, text('Delete everything'));
    await answer(t, 'delet');
    expect(text('Nothing was deleted.'), findsOneWidget);
    await tapAndSettle(t, text('Delete everything'));
    await answer(t, 'delete');
    expect(h.planner.tasks(), isEmpty);
    expect(h.store.undoToken, isNull);
  });

  testWidgets('DTA-8 every file action says why it failed', (t) async {
    h.device.fileError = 'No app here can choose files';
    h.planner.add('Keep');
    await h.start(t);
    await yourData(t);
    for (final action in ['Restore a backup', 'Import tasks', 'JSON']) {
      if (action == 'JSON') await tapAndSettle(t, text('Export as a file'));
      await tapAndSettle(t, text(action));
      expect(text('No app here can choose files'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
    }
  });

  testWidgets('DTA-2 a restore that cannot keep a copy changes nothing', (
    t,
  ) async {
    h.useSnapshots(Snapshots(h.store, _FullVault(), '0' * 64));
    final other = Harness()..planner.add('From the backup');
    h.device.picked = await t.runAsync(
      () => makeBackup(other.store, 'passphrase', rounds: 2),
    );
    h.planner.add('Here already');
    await h.start(t);
    await tapAndSettle(t, tip('Settings'));
    await tapAndSettle(t, text('Backup and restore'));
    await tapAndSettle(t, text('Restore a backup'));
    await t.enterText(key('ask'), 'passphrase');
    await tapAndSettle(t, text('OK'));
    await tapAndSettle(t, text('Replace'));
    expect(t.takeException(), isNull);
    expect(has('nothing was changed'), findsOneWidget);
    expect(h.planner.tasks().single.title, 'Here already');
  });
}
