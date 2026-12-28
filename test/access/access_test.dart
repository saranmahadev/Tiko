import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/backup.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/data/vault.dart';

import '../support/harness.dart';

Finder key(String k) => find.byKey(Key(k));
Finder text(String t) => find.text(t);

void main() {
  late Harness h;
  late Planner p;
  setUp(() {
    h = Harness();
    p = Planner(h.store);
  });

  Uint8List bytes(String s) => utf8.encode(s);

  test('ACC-1 attachments are stored, backed up and removed', () async {
    final t = p.add('Lease');
    final id = p.attach(t.id, 'lease.txt', bytes('the terms'));
    expect(p.attachments(t.id).single.$2, 'lease.txt');
    expect(utf8.decode(h.store.db.blob(id)!), 'the terms');
    final file = await makeBackup(h.store, 'horse staple', rounds: 2);
    final other = Harness().store;
    await restoreBackup(other, file, 'horse staple');
    expect(utf8.decode(other.db.blob(id)!), 'the terms');
    expect(
      () => p.attach(t.id, 'big', Uint8List(11 * 1024 * 1024)),
      throwsArgumentError,
    );
    p.delete(t.id);
    p.emptyOldTrash(all: true);
    p.dropOrphans();
    expect(h.store.db.blob(id), isNull);
    expect(h.store.all('file'), isEmpty);
  });

  test('ACC-2 daily snapshots keep seven and restore', () async {
    final vault = MemoryVault();
    final snapshots = Snapshots(h.store, vault, 'device key');
    p.add('Kept');
    for (var d = 1; d <= 9; d++) {
      h.now = DateTime(2027, 1, d, 9);
      await snapshots.takeIfDue();
      await snapshots.takeIfDue();
    }
    expect(await snapshots.list(), hasLength(7));
    p.add('Later');
    await snapshots.restore((await snapshots.list()).first);
    expect(p.tasks().map((t) => t.title), ['Kept']);
    await snapshots.clear();
    expect(await snapshots.list(), isEmpty);
  });

  testWidgets('ACC-3 shortcuts can be changed', (t) async {
    h.store.setSetting('key.add', 'q');
    await h.start(t);
    await t.sendKeyEvent(LogicalKeyboardKey.keyN);
    await t.pumpAndSettle();
    expect(text('New task'), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.keyQ);
    await t.pumpAndSettle();
    expect(text('New task'), findsOneWidget);
  });

  testWidgets('ACC-4 swipes do what was chosen', (t) async {
    h.store.setSetting('swipe.left', 'done');
    h.store.setSetting('swipe.right', 'someday');
    p.add('One', {'planned': '2026-12-28'});
    p.add('Two', {'planned': '2026-12-28'});
    await h.start(t);
    await t.drag(text('One'), const Offset(-800, 0));
    await t.pumpAndSettle();
    await t.drag(text('Two'), const Offset(800, 0));
    await t.pumpAndSettle();
    final all = p.tasks().toList();
    expect(all[0].done, isTrue);
    expect(all[1].someday, isTrue);
  });

  testWidgets('ACC-5 the font can be changed', (t) async {
    await h.start(t);
    await tapAndSettle(t, key('tab-More'));
    await tapAndSettle(t, key('settings'));
    await tapAndSettle(t, key('dyslexic'));
    final theme = Theme.of(t.element(text('Settings')));
    expect(theme.textTheme.bodyMedium!.fontFamily, 'OpenDyslexic');
  });

  testWidgets('ACC-6 contrast and touch targets', (t) async {
    final handle = t.ensureSemantics();
    p.add('A task', {'planned': '2026-12-28', 'priority': 1});
    p.addProject('Home');
    for (final theme in ['light', 'dark']) {
      h.store.setSetting('theme', theme);
      await h.start(t);
      for (final tab in ['Today', 'Plan', 'Lists', 'More']) {
        await tapAndSettle(t, key('tab-$tab'));
        await expectLater(t, meetsGuideline(textContrastGuideline));
        await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      }
      await tapAndSettle(t, key('tab-Today'));
    }
    handle.dispose();
  });
}
