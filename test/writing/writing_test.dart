import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/organise/templates.dart';
import 'package:tiko/ui/notes.dart';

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

  const notes =
      '# Packing\n- [ ] pack\n- [x] book\n- bullet\n**bold** and *soft* `code` '
      '[site](https://example.org)';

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

  testWidgets('WRT-2 dragging sets the order', (t) async {
    for (final title in ['First', 'Second', 'Third']) {
      p.add(title, {'planned': '2026-12-28'});
    }
    await h.start(t);
    final drag = await t.startGesture(t.getCenter(text('Third')));
    await t.pump(const Duration(seconds: 1));
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(const Offset(0, -30));
      await t.pump(const Duration(milliseconds: 50));
    }
    await drag.up();
    await t.pumpAndSettle();
    expect(p.today(evening: false).map((x) => x.title), [
      'Third',
      'First',
      'Second',
    ]);
    // Lists drag by long press on Android, by a handle on desktop.
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('WRT-3 projects have sections', (t) async {
    final home = p.addProject('Home');
    p.add('Paint', {'projectId': home.id});
    await h.start(t);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, text('Home'));
    await tapAndSettle(t, key('add-section'));
    await t.enterText(key('ask'), 'Garden');
    await tapAndSettle(t, text('OK'));
    expect(p.project(home.id)!.sections, ['Garden']);
    p.update(p.tasks().single.id, {'section': 'Garden'});
    await t.pumpAndSettle();
    expect(text('Garden'), findsOneWidget);
  });

  testWidgets('WRT-4 the palette reaches actions and tasks', (t) async {
    p.add('Renew passport');
    await h.start(t);
    await tapAndSettle(t, key('palette'));
    await t.enterText(key('command'), 'habi');
    await t.pumpAndSettle();
    await tapAndSettle(t, text('Habits'));
    expect(text('New habit'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    await tapAndSettle(t, key('palette'));
    await t.enterText(key('command'), 'passp');
    await t.pumpAndSettle();
    await tapAndSettle(t, text('Renew passport'));
    expect(key('edit'), findsOneWidget);
  });

  test('WRT-5 backlinks find what points here', () {
    final a = p.add('A');
    p.add('B', {
      'links': [a.id],
    });
    expect(p.backlinks(a.id).single.title, 'B');
  });

  testWidgets('WRT-6 fields have types', (t) async {
    p.addField('Cost', 'number');
    p.addField('Due back', 'date');
    p.addField('Room', 'choice', ['Hall', 'Attic']);
    final task = p.add('Box', {'planned': '2026-12-28'});
    h.store.setSetting('mode', 'power');
    await h.start(t);
    await tapAndSettle(t, text('Box'));
    await tapAndSettle(t, key('edit'));
    await t.scrollUntilVisible(
      key('field-Cost'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.enterText(key('field-Cost'), '12');
    await tapAndSettle(t, text('Attic'));
    await tapAndSettle(t, key('save'));
    expect(p.task(task.id)!.custom, {'Cost': '12', 'Room': 'Attic'});
  });

  test('WRT-7 milestones show progress', () {
    final home = p.addProject('Home');
    final m = p.addMilestone(home.id, 'Painted', DateTime(2027, 1, 10));
    p.complete(p.add('Walls', {'projectId': home.id, 'milestoneId': m}).id);
    p.add('Doors', {'projectId': home.id, 'milestoneId': m});
    expect(p.milestoneProgress(home.id, m), (1, 2));
  });

  test('WRT-8 a task with a checklist becomes a template', () {
    final t = p.add('Pack', {'notes': '- [x] socks\n- [ ] charger'});
    p.add('Passport', {'parentId': t.id});
    saveTaskTemplate(p, t.id);
    final id = h.store.all('template').single['id'] as String;
    final project = applyTemplate(p, id);
    final made = p.inProject(project.id).single;
    expect(made.notes, '- [ ] socks\n- [ ] charger');
    expect(p.subtasks(made.id).single.title, 'Passport');
  });
}
