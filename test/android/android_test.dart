import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/planner.dart';

import '../support/harness.dart';

Finder key(String k) => find.byKey(Key(k));

void main() {
  late Harness h;
  late Planner p;
  setUp(() {
    h = Harness();
    p = Planner(h.store);
  });

  testWidgets('AND-1 onboarding picks a mode and can add samples', (t) async {
    await h.start(t, onboarded: false);
    await tapAndSettle(t, find.text('Get started'));
    await tapAndSettle(t, key('mode-simple'));
    await tapAndSettle(t, key('samples'));
    await tapAndSettle(t, find.text('Continue'));
    expect(h.store.setting('mode'), 'simple');
    expect(p.tasks(), isNotEmpty);
    expect(key('screen-Today'), findsOneWidget);
  });

  testWidgets('AND-2 simple mode hides planning, focus and insight', (t) async {
    h.store.setSetting('mode', 'simple');
    await h.start(t);
    await tapAndSettle(t, key('tab-Plan'));
    expect(key('plan-morning'), findsNothing);
    expect(key('plan-board'), findsNothing);
    await tapAndSettle(t, key('tab-More'));
    for (final k in ['focus-timer', 'habits', 'insights', 'year']) {
      expect(key(k), findsNothing);
    }
    expect(key('data'), findsOneWidget);
  });

  testWidgets('AND-3 appearance follows the settings', (t) async {
    await h.start(t);
    await tapAndSettle(t, key('tab-More'));
    await tapAndSettle(t, key('settings'));
    await tapAndSettle(t, find.text('Dark'));
    await tapAndSettle(t, key('contrast'));
    await tapAndSettle(t, key('compact'));
    await tapAndSettle(t, key('motion'));
    final context = t.element(find.text('Settings'));
    final theme = Theme.of(context);
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.onSurfaceVariant, theme.colorScheme.onSurface);
    expect(theme.visualDensity, VisualDensity.compact);
    expect(MediaQuery.of(context).disableAnimations, isTrue);
  });

  testWidgets('AND-4 keys add and move between tabs; rows swipe', (t) async {
    p.add('Swipe me', {'planned': '2026-12-28'});
    await h.start(t);
    await t.drag(find.text('Swipe me'), const Offset(-800, 0));
    await t.pumpAndSettle();
    expect(p.tasks().single.planned, DateTime(2026, 12, 29));
    await t.sendKeyEvent(LogicalKeyboardKey.digit3);
    await t.pumpAndSettle();
    expect(key('screen-Lists'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.keyN);
    await t.pumpAndSettle();
    expect(find.text('New task'), findsOneWidget);
  });

  testWidgets('AND-5 main screens survive double text and are labelled', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    p.add('A fairly long task title that has to wrap somewhere', {
      'planned': '2026-12-28',
      'deadline': '2026-12-31',
      'estimate': 600,
      'priority': 1,
    });
    p.add('Old', {'planned': '2026-12-01'});
    p.addProject('A project with a long name');
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await h.start(t);
    for (final tab in ['Today', 'Plan', 'Lists', 'More']) {
      await tapAndSettle(t, key('tab-$tab'));
      expect(t.takeException(), isNull, reason: tab);
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    }
    await tapAndSettle(t, key('add'));
    expect(t.takeException(), isNull, reason: 'add');
    handle.dispose();
  });

  testWidgets('AND-6 reminders and widget follow the tasks', (t) async {
    await h.start(t);
    p.add('Pay rent', {
      'planned': '2026-12-28',
      'reminders': [
        {'from': 'planned', 'days': 0, 'at': 1080},
      ],
    });
    await t.pumpAndSettle();
    expect(h.device.scheduled.single.at, DateTime(2026, 12, 28, 18));
    expect(h.device.widgetLines, ['Pay rent']);
    h.store.setSetting('lock.pin', 'x|y');
    await t.pumpAndSettle();
    expect(h.device.widgetLines, isEmpty);
    expect(h.device.scheduled.single.title, 'Tiko reminder');
  });

  testWidgets('AND-7 shortcuts and shared text open the add sheet', (t) async {
    h.device.launch = 'share:Read this article';
    await h.start(t);
    expect(find.text('New task'), findsOneWidget);
    expect(find.text('Read this article'), findsOneWidget);
  });

  test('AND-8 releases are signed, checked in CI and ask little', () {
    String read(String path) => File(path).readAsStringSync();
    expect(read('android/app/build.gradle.kts'), contains('key.properties'));
    expect(read('.gitignore'), contains('android/key.properties'));
    for (final workflow in ['ci', 'release']) {
      final yaml = read('.github/workflows/$workflow.yml');
      expect(yaml, contains('tool/check_manifest.dart'));
      expect(yaml, contains('scripts/check_apk_permissions.sh'));
    }
  });
}
