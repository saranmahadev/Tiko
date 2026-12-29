import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

  testWidgets('LST-2 lists are made, renamed and deleted', (t) async {
    await h.start(t);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, tip('New list'));
    await tapAndSettle(t, key('create-list'));
    expect(text('Give the list a name'), findsOneWidget);
    await t.enterText(key('list-name'), 'Garden');
    await tapAndSettle(t, key('icon-flag'));
    await tapAndSettle(t, key('create-list'));
    expect(h.planner.lists().single.icon, 'flag');
    await tapAndSettle(t, text('Garden'));
    await tapAndSettle(t, key('add-here'));
    await t.enterText(key('title'), 'Seeds');
    await tapAndSettle(t, key('save'));
    await tapAndSettle(t, tip('Rename or delete list'));
    await tapAndSettle(t, text('Rename'));
    await t.enterText(key('ask'), 'Yard');
    await tapAndSettle(t, text('OK'));
    expect(text('Yard'), findsOneWidget);
    await tapAndSettle(t, tip('Rename or delete list'));
    await tapAndSettle(t, text('Delete list'));
    await tapAndSettle(t, text('Delete'));
    expect(h.planner.lists(), isEmpty);
    expect(h.planner.inbox().single.title, 'Seeds');
    expect(text('List deleted'), findsOneWidget);
  });

  testWidgets('LST-3 long press selects several', (t) async {
    for (final name in ['One', 'Two', 'Three']) {
      h.planner.add(name);
    }
    await h.start(t);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, text('Inbox'));
    await t.longPress(text('One'));
    await t.pumpAndSettle();
    await tapAndSettle(t, text('Two'));
    expect(text('2 selected'), findsOneWidget);
    await tapAndSettle(t, key('bulk-Move'));
    await tapAndSettle(t, text('Tomorrow'));
    expect(h.planner.on(DateTime(2026, 12, 29)), hasLength(2));
    await tapAndSettle(t, text('Undo'));
    expect(h.planner.inbox(), hasLength(3));
    await t.longPress(text('Three'));
    await t.pumpAndSettle();
    await back(t);
    expect(text('Inbox'), findsWidgets);
    await t.longPress(text('Three'));
    await t.pumpAndSettle();
    await tapAndSettle(t, key('bulk-Done'));
    expect(h.planner.tasks().where((x) => x.done).single.title, 'Three');
  });

  testWidgets('LST-4 Someday holds what is put aside', (t) async {
    h.planner.add('Learn to sail', someday: true);
    await h.start(t);
    expect(text('Learn to sail'), findsNothing);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, text('Someday'));
    expect(text('Learn to sail'), findsOneWidget);
  });

  testWidgets('LST-5 search by words and chips', (t) async {
    h.planner.add('Send report', priority: 1, date: h.today);
    h.planner.add('Expense report');
    h.planner.add('Old report', done: true);
    await h.start(t);
    await tapAndSettle(t, key('tab-Search'));
    await t.enterText(key('query'), 'report');
    await t.pumpAndSettle();
    expect(text('3 found'), findsOneWidget);
    await tapAndSettle(t, text('Open'));
    expect(text('2 found'), findsOneWidget);
    await tapAndSettle(t, text('High priority'));
    expect(text('1 found'), findsOneWidget);
    await tapAndSettle(t, text('High priority'));
    await tapAndSettle(t, text('Has a date'));
    expect(text('1 found'), findsOneWidget);
    await tapAndSettle(t, text('Done'));
    expect(text('0 found'), findsOneWidget);
  });

  testWidgets('LST-6 deleting a list can be undone', (t) async {
    h.planner.addList('Work');
    await h.start(t);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, text('Work'));
    await tapAndSettle(t, tip('Rename or delete list'));
    await tapAndSettle(t, text('Delete list'));
    await tapAndSettle(t, text('Delete'));
    await tapAndSettle(t, text('Undo'));
    expect(h.planner.lists().single.name, 'Work');
  });
}
