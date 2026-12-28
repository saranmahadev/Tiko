import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/domain/query.dart';
import 'package:tiko/organise/templates.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  late Planner p;
  setUp(() {
    h = Harness();
    p = Planner(h.store);
  });

  List<String> find(String q) => p.search(q).map((t) => t.title).toList();

  test('ORG-1 search looks at title, notes and tags', () {
    p.add('Buy milk');
    p.add('Errand', {'notes': 'milk and bread'});
    p.add('Cow', {
      'tags': ['milk'],
    });
    p.add('Other');
    expect(find('MILK'), ['Buy milk', 'Errand', 'Cow']);
  });

  test('ORG-2 queries combine filters and can be saved', () {
    p.add('Soon', {'deadline': '2026-12-31', 'priority': 1});
    p.add('Far', {'deadline': '2027-03-01', 'priority': 1});
    p.add('Work', {
      'deadline': '2026-12-31',
      'priority': 2,
      'tags': ['work/a'],
    });
    expect(find('deadline<7d & p<=2 & !#work'), ['Soon']);
    expect(find('is:open p=2'), ['Work']);
    expect(queryMatches(p.tasks().first, 'planned:none', p.day), isTrue);
    p.saveView('Due soon', 'deadline<7d');
    expect(p.views().single.$2, 'deadline<7d');
  });

  testWidgets('ORG-3 many tasks change at once', (t) async {
    p.add('One');
    p.add('Two');
    await h.start(t);
    await tapAndSettle(t, find_('tab-Lists'));
    await tapAndSettle(t, find_('search'));
    await t.enterText(find_('query'), 'is:open');
    await t.pumpAndSettle();
    await tapAndSettle(t, find_('select-all'));
    await tapAndSettle(t, find_('bulk-Today'));
    expect(
      p.tasks().map((x) => x.planned),
      everyElement(DateTime(2026, 12, 28)),
    );
    h.store.undo();
    expect(p.tasks().map((x) => x.planned), everyElement(isNull));
  });

  test('ORG-4 someday ideas come back after 90 days', () {
    final t = p.add('Learn piano', {'someday': true});
    expect(p.staleSomeday(), isEmpty);
    h.now = DateTime(2027, 4, 1);
    expect(p.staleSomeday().single.id, t.id);
    p.update(t.id, {'someday': true});
    expect(p.staleSomeday(), isEmpty);
  });

  test('ORG-5 a template recreates tasks with relative dates', () {
    final trip = p.addProject('Trip');
    final a = p.add('Book', {'projectId': trip.id, 'planned': '2026-12-30'});
    p.add('Passport', {'parentId': a.id, 'projectId': trip.id});
    saveTemplate(p, trip.id);
    final copy = applyTemplate(
      p,
      p.store.all('template').single['id'] as String,
    );
    final tasks = p.inProject(copy.id);
    expect(tasks.single.title, 'Book');
    expect(tasks.single.planned, DateTime(2026, 12, 30));
    expect(p.subtasks(tasks.single.id).single.title, 'Passport');
  });

  test('ORG-6 blocked and later steps stay off Today', () {
    final project = p.addProject('Move', fields: {'sequential': true});
    final first = p.add('Pack', {
      'projectId': project.id,
      'planned': '2026-12-28',
    });
    p.add('Ship', {'projectId': project.id, 'planned': '2026-12-28'});
    final other = p.add('Keys', {
      'planned': '2026-12-28',
      'blockedBy': [first.id],
    });
    expect(p.today(evening: false).map((t) => t.title), ['Pack']);
    p.complete(first.id);
    expect(p.today(evening: false).map((t) => t.title), ['Ship', 'Keys']);
    expect(p.available(p.task(other.id)!), isTrue);
  });

  test('ORG-7 waiting tasks, custom fields and links are kept', () {
    final a = p.add('Quote', {
      'status': 'waiting',
      'waitingFor': 'Sam',
      'followUp': '2026-12-28',
    });
    p.add('Sign', {
      'custom': {'Ref': 'A1'},
      'links': [a.id],
    });
    expect(p.waiting().single.waitingFor, 'Sam');
    expect(find('is:waiting'), ['Quote']);
    expect(p.tasks().last.links, [a.id]);
  });

  test('ORG-8 any change can be undone and tasks keep history', () {
    final a = p.add('Draft');
    p.update(a.id, {'title': 'Final'});
    expect(p.history(a.id), hasLength(1));
    p.restore(p.history(a.id).single);
    expect(p.task(a.id)!.title, 'Draft');
    h.store.undo();
    expect(p.task(a.id)!.title, 'Final');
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

  testWidgets('ORG-10 an archived project can be brought back', (t) async {
    final old = p.addProject('Old flat');
    p.updateProject(old.id, {'archived': true});
    await h.start(t);
    await tapAndSettle(t, find_('tab-Lists'));
    await tapAndSettle(t, text_('Archived projects'));
    await tapAndSettle(t, text_('Bring back'));
    expect(p.projects().single.name, 'Old flat');
  });
}

Finder find_(String key) => find.byKey(Key(key));

Finder text_(String text) => find.text(text);
