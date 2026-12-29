import 'dart:io';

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

  testWidgets('AND-3 appearance follows the settings', (t) async {
    await h.start(t);
    await tapAndSettle(t, find.byTooltip('Settings'));
    await tapAndSettle(t, find.text('Dark'));
    await tapAndSettle(t, key('contrast'));
    await tapAndSettle(t, key('motion'));
    final context = t.element(find.byType(Scaffold).last);
    final theme = Theme.of(context);
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.onSurfaceVariant, theme.colorScheme.onSurface);
    expect(MediaQuery.of(context).disableAnimations, isTrue);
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
    for (final tab in ['Today', 'Plan', 'Lists', 'Search']) {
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
