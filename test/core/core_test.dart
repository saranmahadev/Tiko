import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/backup.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/data/vault.dart';
import 'package:tiko/domain/reminders.dart';
import 'package:tiko/ui/notes.dart';

import '../support/harness.dart';

Finder key(String k) => find.byKey(Key(k));
Finder text(String t) => find.text(t);
Uint8List bytes(String s) => utf8.encode(s);

void main() {
  late Harness h;
  late Planner p;
  setUp(() {
    h = Harness();
    p = Planner(h.store);
  });

  List<String> found(String q) => p.search(q).map((t) => t.title).toList();

  const notes =
      '# Packing\n- [ ] pack\n- [x] book\n- bullet\n**bold** and *soft* `code` '
      '[site](https://example.org)';

  test('VW-3 a fixed time zone keeps the instant', () {
    final t = p.add('Stand-up', {'planned': '2027-01-05', 'zone': 330});
    final at = reminderTime(t, {
      'from': 'planned',
      'days': 0,
      'at': 600,
    }, null)!;
    expect(at.toUtc(), DateTime.utc(2027, 1, 5, 4, 30));
  });

  test('VW-4 digests sum up the morning and evening', () {
    p.add('A', {'planned': '2026-12-29'});
    final found = digests(p.tasks(), p.now);
    expect(found.map((n) => (n.at, n.body)), [
      (DateTime(2026, 12, 29, 8), '1 planned today'),
      (DateTime(2026, 12, 29, 20), '1 still open'),
    ]);
  });

  test('ORG-1 search looks at title, notes and tags', () {
    p.add('Buy milk');
    p.add('Errand', {'notes': 'milk and bread'});
    p.add('Cow', {
      'tags': ['milk'],
    });
    p.add('Other');
    expect(found('MILK'), ['Buy milk', 'Errand', 'Cow']);
  });

  test('ORG-8 any change can be undone and tasks keep history', () {
    final a = p.add('Draft');
    p.update(a.id, {'title': 'Final'});
    expect(p.history(a.id), hasLength(1));
    h.store.undo();
    expect(p.task(a.id)!.title, 'Draft');
  });

  test('ORG-9 deleted tasks stay 30 days in the trash', () {
    final a = p.add('Old');
    p.delete(a.id);
    expect(p.tasks(), isEmpty);
    expect(p.trash(), hasLength(1));
    p.recover(a.id);
    expect(p.tasks(), hasLength(1));
    p.delete(a.id);
    h.now = DateTime(2027, 1, 28);
    p.emptyOldTrash();
    expect(h.store.all('task'), isEmpty);
    expect(h.store.all('history'), isEmpty);
  });

  test('ORG-10 done tasks are logged by day', () {
    p.complete(p.add('A').id);
    h.now = DateTime(2026, 12, 29, 9);
    p.complete(p.add('B').id);
    expect(p.log().map((e) => (e.$1.day, e.$2.single.title)), [
      (29, 'B'),
      (28, 'A'),
    ]);
  });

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

  test('TSK-6 completing a parent completes its subtasks', () {
    final p = Planner(Harness().store);
    final parent = p.add('Trip');
    final a = p.add('Trains', {'parentId': parent.id});
    p.add('Stay', {'parentId': parent.id});
    p.complete(a.id);
    expect(p.progress(parent.id), (1, 2));
    p.complete(parent.id);
    expect(p.progress(parent.id), (2, 2));
    p.complete(parent.id, done: false);
    expect(p.task(parent.id)!.done, isFalse);
  });

  testWidgets('WRT-1 notes render and checklists tick', (t) async {
    final task = p.add('Trip', {'planned': '2026-12-28', 'notes': notes});
    await h.start(t);
    await tapAndSettle(t, text('Trip'));
    expect(text('Packing'), findsOneWidget);
    expect(find.textContaining('**'), findsNothing);
    await tapAndSettle(t, key('tick-pack'));
    expect(p.task(task.id)!.notes, contains('- [x] pack'));
    expect(toggleCheck('- [x] a\n- [ ] b', 1), '- [x] a\n- [x] b');
    expect(links('see [a](https://a.org) and http://b.org.'), [
      'https://a.org',
      'http://b.org',
    ]);
    expect(links('[x](javascript:alert)'), isEmpty);
  });

  testWidgets('ACC-6 contrast and touch targets', (t) async {
    final handle = t.ensureSemantics();
    p.add('A task', {'planned': '2026-12-28', 'priority': 1});
    p.addProject('Home');
    for (final theme in ['light', 'dark']) {
      h.store.setSetting('theme', theme);
      await h.start(t);
      // Tall enough that nothing is half scrolled out of sight.
      t.view.physicalSize = const Size(1170, 4500);
      await t.pumpAndSettle();
      for (final tab in ['Today', 'Plan', 'Lists', 'Search']) {
        await tapAndSettle(t, key('tab-$tab'));
        await expectLater(t, meetsGuideline(textContrastGuideline));
        await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      }
      await tapAndSettle(t, key('tab-Today'));
    }
    handle.dispose();
  });

  testWidgets('ACC-5 the font can be changed', (t) async {
    await h.start(t);
    await tapAndSettle(t, find.byTooltip('Settings'));
    await tapAndSettle(t, key('dyslexic'));
    final theme = Theme.of(t.element(find.byType(Scaffold).last));
    expect(theme.textTheme.bodyMedium!.fontFamily, 'OpenDyslexic');
  });
}
