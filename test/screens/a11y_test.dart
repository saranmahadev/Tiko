import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

const _tabs = ['Today', 'Plan', 'Lists', 'Search'];

void main() {
  testWidgets('UI-4 main screens survive double text, labelled', (t) async {
    final handle = t.ensureSemantics();
    final h = Harness();
    h.planner.add(
      'A fairly long task title that has to wrap somewhere',
      date: h.today,
      priority: 1,
    );
    h.planner.add('Old', date: DateTime(2026, 12, 1));
    h.planner.addList('A list with a long name');
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await h.start(t);
    for (final tab in _tabs) {
      await tapAndSettle(t, key('tab-$tab'));
      expect(t.takeException(), isNull, reason: tab);
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    }
    await tapAndSettle(t, key('add'));
    expect(t.takeException(), isNull, reason: 'add');
    handle.dispose();
  });

  testWidgets('UI-4 contrast and tap target size, light and dark', (t) async {
    final handle = t.ensureSemantics();
    final h = Harness();
    h.planner.add('A task', date: h.today, priority: 1);
    h.planner.addList('Home');
    for (final theme in ['light', 'dark']) {
      h.store.setSetting('theme', theme);
      await h.start(t);
      // Tall enough that nothing is half scrolled out of sight.
      t.view.physicalSize = const Size(1170, 4500);
      await t.pumpAndSettle();
      for (final tab in _tabs) {
        await tapAndSettle(t, key('tab-$tab'));
        await expectLater(t, meetsGuideline(textContrastGuideline));
        await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      }
      await tapAndSettle(t, key('tab-Today'));
    }
    handle.dispose();
  });
}
