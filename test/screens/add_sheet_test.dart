import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

  Future<void> add(WidgetTester t, String title) async {
    await tapAndSettle(t, key('add'));
    await t.enterText(key('title'), title);
    await tapAndSettle(t, key('save'));
  }

  testWidgets('CAP-1 one sheet: type, then tap what matters', (t) async {
    final list = h.planner.addList('Health');
    await h.start(t);
    await tapAndSettle(t, key('tab-Lists'));
    await tapAndSettle(t, key('add'));
    await t.enterText(key('title'), 'Call the dentist');
    await tapAndSettle(t, key('pill-when'));
    await tapAndSettle(t, text('Tomorrow'));
    await tapAndSettle(t, key('pill-remind'));
    await tapAndSettle(t, text('Late morning'));
    await tapAndSettle(t, key('pill-list'));
    await tapAndSettle(t, find.text('Health').last);
    await tapAndSettle(t, key('pill-priority'));
    await tapAndSettle(t, text('High'));
    expect(text('Add to tomorrow'), findsOneWidget);
    await tapAndSettle(t, key('save'));
    final task = h.planner.tasks().single;
    expect(
      (task.date, task.listId, task.priority, task.remindAt),
      (DateTime(2026, 12, 29), list.id, 1, 600),
    );
    expect(h.device.scheduled.single.at, DateTime(2026, 12, 29, 10));
  });

  testWidgets('CAP-2 a task added is where the message says', (t) async {
    await h.start(t);
    await add(t, 'Buy milk');
    expect(text('Buy milk'), findsOneWidget);
    expect(text('Added to Today'), findsOneWidget);
    await tapAndSettle(t, key('tab-Lists'));
    await add(t, 'Someday thing');
    expect(text('Added to Inbox'), findsOneWidget);
    expect(h.planner.inbox().single.title, 'Someday thing');
  });

  testWidgets('CAP-3 an empty title is answered; typing is kept', (t) async {
    await h.start(t);
    await tapAndSettle(t, key('add'));
    await tapAndSettle(t, key('save'));
    expect(text('Type what you need to do'), findsOneWidget);
    await t.enterText(key('title'), 'Half typed');
    await back(t);
    expect(text('Discard what you typed?'), findsOneWidget);
    await tapAndSettle(t, text('Keep editing'));
    expect(text('Half typed'), findsOneWidget);
    await tapAndSettle(t, tip('Close'));
    await tapAndSettle(t, text('Discard'));
    expect(key('title'), findsNothing);
    await tapAndSettle(t, key('add'));
    await back(t);
    expect(key('title'), findsNothing);
    expect(h.planner.tasks(), isEmpty);
  });

  testWidgets('CAP-4 the add button stays above the keyboard', (t) async {
    await h.start(t);
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    await t.pumpAndSettle();
    await tapAndSettle(t, key('add'));
    t.view.viewInsets = const FakeViewPadding(bottom: 250);
    await t.pumpAndSettle();
    expect(key('save').hitTestable(), findsOneWidget);
    expect(t.getBottomLeft(key('save')).dy, lessThanOrEqualTo(390));
  });

  testWidgets('CAP-5 shortcuts and shared text open the sheet', (t) async {
    h.device.launch = 'share:Read this article';
    await h.start(t);
    expect(text('New task'), findsOneWidget);
    expect(text('Read this article'), findsOneWidget);
  });

  testWidgets('CAP-6 a past day or time is not offered', (t) async {
    await h.start(t);
    await tapAndSettle(t, key('add'));
    await t.enterText(key('title'), 'Ring mum');
    await tapAndSettle(t, key('pill-remind'));
    expect(text('Morning'), findsNothing);
    await tapAndSettle(t, text('Evening'));
    await tapAndSettle(t, key('pill-when'));
    await tapAndSettle(t, text('Pick a date'));
    expect(
      t.widget<DatePickerDialog>(find.byType(DatePickerDialog)).firstDate,
      h.today,
    );
    await tapAndSettle(t, text('Cancel'));
    await back(t);
    await tapAndSettle(t, key('save'));
    expect(h.device.scheduled.map((n) => n.at), [DateTime(2026, 12, 28, 18)]);
  });

  testWidgets('CAP-7 a title already on the list is pointed out', (t) async {
    h.planner.add('Buy milk');
    await h.start(t);
    await tapAndSettle(t, key('add'));
    await t.enterText(key('title'), 'buy MILK');
    await t.pumpAndSettle();
    expect(text('Already on your list: Buy milk'), findsOneWidget);
  });
}
