import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/domain/reminders.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

  List<DateTime> ringing([Quiet? quiet]) => [
    for (final n in notices(h.planner.tasks(), h.planner.now, quiet: quiet))
      n.at,
  ];

  test('REM-1 rings on the day, unless done, parked or past', () {
    final p = h.planner;
    p.add('Pay', date: DateTime(2026, 12, 29), remindAt: 540);
    p.add('Gone by', date: h.today, remindAt: 60);
    p.add('No time', date: h.today);
    p.add('Parked', date: h.today, remindAt: 1080, someday: true);
    p.add('Done', date: h.today, remindAt: 1080, done: true);
    expect(ringing(), [DateTime(2026, 12, 29, 9)]);
    final notice = notices(p.tasks(), p.now).single;
    expect((notice.title, notice.body), ('Pay', 'Planned for today'));
  });

  test('REM-2 quiet hours push a reminder to their end', () {
    final p = h.planner;
    p.add('Late', date: h.today, remindAt: 1380);
    p.add('Early', date: DateTime(2026, 12, 29), remindAt: 300);
    const overnight = (from: 1320, to: 420);
    expect(ringing(overnight), [
      DateTime(2026, 12, 29, 7),
      DateTime(2026, 12, 29, 7),
    ]);
    const lunch = (from: 720, to: 780);
    p.add('Noon', date: h.today, remindAt: 740);
    expect(ringing(lunch), contains(DateTime(2026, 12, 28, 13)));
    expect(quietHours('1320-420'), overnight);
    expect(quietHours(''), isNull);
    expect(quietHours('a-b'), isNull);
    expect(isQuiet(overnight, 0), isTrue);
    expect(isQuiet(overnight, 420), isFalse);
  });

  test('REM-3 summaries count the morning and evening', () {
    final p = h.planner;
    final a = p.add('A', date: DateTime(2026, 12, 29));
    p.add('A step', parentId: a.id, date: DateTime(2026, 12, 29));
    p.add('Finished', date: DateTime(2026, 12, 29), done: true);
    final found = digests(p.tasks(), p.now);
    expect(found.map((n) => (n.at, n.body)), [
      (DateTime(2026, 12, 29, 8), '1 planned today'),
      (DateTime(2026, 12, 29, 20), '1 still open'),
    ]);
  });
}
