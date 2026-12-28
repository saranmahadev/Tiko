import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/planner.dart';

import '../support/harness.dart';

Finder key(String k) => find.byKey(Key(k));
Finder text(String t) => find.text(t);
Finder has(String t) => find.textContaining(t);

Future<void> back(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await t.pumpAndSettle();
}

void main() {
  testWidgets('STB-18 first day, next morning, a week away', (t) async {
    final h = Harness();
    final p = Planner(h.store);
    await h.start(t, onboarded: false);
    await tapAndSettle(t, text('Get started'));
    await tapAndSettle(t, key('mode-simple'));
    await tapAndSettle(t, text('Continue'));
    expect(has('Tap + to add'), findsOneWidget);
    for (final title in ['Buy milk', 'Call the bank', 'Fix the tap']) {
      await tapAndSettle(t, key('add'));
      await t.enterText(key('title'), title);
      await tapAndSettle(t, key('save'));
      expect(text(title), findsOneWidget);
    }
    await tapAndSettle(t, key('check-Buy milk'));
    await tapAndSettle(t, text('Undo'));
    expect(p.tasks().where((x) => x.done), isEmpty);
    await tapAndSettle(t, key('check-Buy milk'));

    await t.pumpWidget(const SizedBox());
    h.now = DateTime(2026, 12, 29, 8);
    await h.start(t);
    expect(text('From earlier'), findsOneWidget);
    expect(text('Call the bank'), findsOneWidget);

    await t.pumpWidget(const SizedBox());
    h.now = DateTime(2027, 1, 5, 8);
    await h.start(t);
    await tapAndSettle(t, key('all-today'));
    expect(p.today(evening: false), hasLength(2));
    await tapAndSettle(t, key('check-Call the bank'));
    await tapAndSettle(t, key('check-Fix the tap'));
    expect(text('All done for today.'), findsOneWidget);
  });

  testWidgets('STB-18 a project from idea to finished', (t) async {
    final h = Harness();
    final p = Planner(h.store);
    await h.start(t);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, find.byTooltip('New project'));
    await t.enterText(key('ask'), 'Trip');
    await tapAndSettle(t, text('OK'));
    await tapAndSettle(t, text('OK'));
    await tapAndSettle(t, text('Trip'));
    final project = p.projects().single;
    p.add('Book train', {'projectId': project.id});
    p.add('Pack', {'projectId': project.id});
    await t.pumpAndSettle();
    await tapAndSettle(t, text('Book train'));
    await tapAndSettle(t, text('Today'));
    await back(t);
    await back(t);
    await tapAndSettle(t, key('tab-Today'));
    await tapAndSettle(t, key('check-Book train'));
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, text('Search'));
    await t.enterText(key('query'), 'pack');
    await t.pumpAndSettle();
    await tapAndSettle(t, text('Pack'));
    await tapAndSettle(t, find.byTooltip('Delete task'));
    await back(t);
    await tapAndSettle(t, text('Trash'));
    await tapAndSettle(t, text('Recover'));
    expect(p.tasks().map((x) => x.title).toSet(), {'Book train', 'Pack'});
  });
}
