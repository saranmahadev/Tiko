import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/domain/day.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

  testWidgets('TDY-1 progress, overdue and swipes', (t) async {
    h.planner.add('Old', date: DateTime(2026, 12, 20));
    h.planner.add('Finish me', date: h.today);
    final move = h.planner.add('Move me', date: h.today);
    await h.start(t);
    expect(text('0 of 2 done'), findsOneWidget);
    expect(text('1 overdue'), findsOneWidget);
    await t.drag(text('Finish me'), const Offset(800, 0));
    await t.pumpAndSettle();
    expect(text('1 of 2 done'), findsOneWidget);
    await t.drag(text('Move me'), const Offset(-800, 0));
    await t.pumpAndSettle();
    expect(h.planner.task(move.id)!.date, DateTime(2026, 12, 29));
    expect(text('All done for today'), findsOneWidget);
  });

  testWidgets('TDY-2 with nothing to do it says what next', (t) async {
    await h.start(t);
    expect(has('Tap + to add'), findsOneWidget);
    h.planner.add('Only', date: h.today);
    await t.pumpAndSettle();
    await tapAndSettle(t, key('check-Only'));
    expect(text('All done for today'), findsOneWidget);
  });

  testWidgets('TDY-3 offers can be taken or dismissed', (t) async {
    for (var i = 0; i < 3; i++) {
      h.planner.add('t$i', date: h.today);
    }
    await h.start(t);
    await tapAndSettle(t, key('offer-summary-yes'));
    expect(h.store.setting('digest'), 'yes');
    expect(key('offer-summary-yes'), findsNothing);
    for (var i = 3; i < 10; i++) {
      h.planner.add('t$i');
    }
    await t.pumpAndSettle();
    await tapAndSettle(t, key('offer-backup-no'));
    expect(key('offer-backup-yes'), findsNothing);
    h.now = h.now.add(const Duration(days: 31));
    h.planner.add('again');
    await t.pumpAndSettle();
    expect(key('offer-backup-yes'), findsOneWidget);
  });

  testWidgets('TDY-3 samples do not trigger an offer', (t) async {
    await h.start(t, onboarded: false);
    await tapAndSettle(t, key('samples'));
    await tapAndSettle(t, key('start'));
    expect(h.planner.tasks(), isNotEmpty);
    expect(key('offer-summary-yes'), findsNothing);
  });

  testWidgets('TDY-4 the day turns when the app comes back', (t) async {
    h.planner.add('Tomorrow job', date: DateTime(2026, 12, 29));
    await h.start(t);
    expect(text('Tomorrow job'), findsNothing);
    await awayAndBack(t, () => h.now = DateTime(2026, 12, 29, 7));
    expect(text('Tomorrow job'), findsOneWidget);
    expect(dayKey(h.today), '2026-12-29');
  });

  testWidgets('TDY-5 the day turns over while the app is open', (t) async {
    h.now = DateTime(2026, 12, 28, 23, 59);
    h.planner.add('For tomorrow', date: DateTime(2026, 12, 29));
    await h.start(t);
    expect(text('For tomorrow'), findsNothing);
    h.now = DateTime(2026, 12, 29, 0, 1);
    await t.pump(const Duration(minutes: 2));
    await t.pumpAndSettle();
    expect(text('For tomorrow'), findsOneWidget);
  });
}
