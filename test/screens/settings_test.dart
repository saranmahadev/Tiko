import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

void main() {
  testWidgets('UI-6 settings are few and plain', (t) async {
    final h = Harness();
    await h.start(t);
    await tapAndSettle(t, tip('Settings'));
    for (final heading in ['Reminders', 'Look and feel']) {
      expect(text(heading), findsOneWidget);
    }
    await tapAndSettle(t, key('quiet'));
    expect(h.store.setting('quiet'), '1320-420');
    await tapAndSettle(t, text('Backup and restore'));
    expect(text('No backup yet'), findsOneWidget);
  });

  testWidgets('UI-3 appearance follows the settings', (t) async {
    final h = Harness();
    await h.start(t);
    await tapAndSettle(t, tip('Settings'));
    for (final choice in [
      text('Dark'),
      key('contrast'),
      key('motion'),
      key('dyslexic'),
    ]) {
      await tapAndSettle(t, choice);
    }
    final context = t.element(find.byType(Scaffold).last);
    final theme = Theme.of(context);
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.onSurfaceVariant, theme.colorScheme.onSurface);
    expect(theme.textTheme.bodyMedium!.fontFamily, 'OpenDyslexic');
    expect(MediaQuery.of(context).disableAnimations, isTrue);
  });
}
