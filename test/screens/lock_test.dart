import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/data/lock.dart';

import '../support/harness.dart';

Future<void> enter(WidgetTester t, String pin) async {
  for (final d in pin.split('')) {
    await t.tap(key('pad-$d'));
  }
  await t.pump();
  // Checking a PIN takes real time.
  await t.runAsync(() async {
    await t.tap(key('pad-unlock'));
    await Future<void>.delayed(const Duration(milliseconds: 100));
  });
  await t.pumpAndSettle();
}

void main() {
  late Harness h;
  late Lock lock;
  setUp(() {
    h = Harness();
    lock = h.deps.lock;
    h.planner.add('Hidden', date: h.today);
  });

  testWidgets('LCK-1 a PIN locks at start and after time away', (t) async {
    await t.runAsync(() => lock.setPin('2468'));
    await h.start(t);
    expect(text('Enter your PIN'), findsOneWidget);
    expect(text('Hidden'), findsNothing);
    await enter(t, '2468');
    expect(text('Hidden'), findsOneWidget);
    await awayAndBack(t, () => h.now = h.now.add(const Duration(minutes: 5)));
    expect(text('Enter your PIN'), findsOneWidget);
  });

  testWidgets('LCK-2 screenshots can be blocked', (t) async {
    await lock.setSecure(true);
    expect(h.device.secure, isTrue);
    h.device.secure = false;
    await h.start(t);
    expect(h.device.secure, isTrue);
  });

  testWidgets('LCK-3 wrong PINs are slowed down', (t) async {
    await t.runAsync(() => lock.setPin('2468'));
    await h.start(t);
    for (var i = 0; i < 5; i++) {
      await enter(t, '0000');
    }
    expect(text('That PIN is not right.'), findsOneWidget);
    await enter(t, '2468');
    expect(has('Too many tries'), findsOneWidget);
    h.now = h.now.add(const Duration(seconds: 31));
    // What was typed during the wait is still there.
    await t.runAsync(() async {
      await t.tap(key('pad-unlock'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await t.pumpAndSettle();
    expect(text('Hidden'), findsOneWidget);
  });

  testWidgets('LCK-1 turning the lock off needs the PIN', (t) async {
    await h.start(t);
    await tapAndSettle(t, tip('Settings'));
    await tapAndSettle(t, text('App lock'));
    Future<void> answer(String s) async {
      await t.enterText(key('ask'), s);
      await tapAndSettle(t, text('OK'));
    }

    await tapAndSettle(t, text('Lock with a PIN'));
    await answer('1234');
    await answer('1234');
    await tapAndSettle(t, text('Lock with a PIN'));
    await answer('9999');
    expect(h.store.setting('lock.pin'), isNotEmpty);
    await tapAndSettle(t, text('Lock with a PIN'));
    await answer('1234');
    expect(h.store.setting('lock.pin'), isEmpty);
  });

  testWidgets('LCK-4 locking clears messages that name tasks', (t) async {
    h.planner.add('Private thing', date: h.today);
    await h.deps.lock.setPin('1234');
    h.store.setSetting('lock.after', '0');
    await h.start(t);
    for (final d in ['1', '2', '3', '4']) {
      await tapAndSettle(t, key('pad-$d'));
    }
    await tapAndSettle(t, key('pad-unlock'));
    await tapAndSettle(t, key('check-Private thing'));
    expect(has('Private thing'), findsWidgets);
    await awayAndBack(t, () {});
    expect(has('Private thing'), findsNothing);
  });

  test('LCK-5 the wait after wrong PINs survives a restart', () async {
    await h.deps.lock.setPin('1234');
    for (var i = 0; i < 5; i++) {
      expect(await h.deps.lock.attempt('0000'), PinResult.wrong);
    }
    final restarted = Harness.over(h.db)..now = h.now;
    expect(await restarted.deps.lock.attempt('1234'), PinResult.wait);
    restarted.now = h.now.add(const Duration(seconds: 31));
    expect(await restarted.deps.lock.attempt('1234'), PinResult.right);
  });
}
