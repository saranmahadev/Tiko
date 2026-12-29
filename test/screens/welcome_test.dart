import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/design/logo.dart';
import 'package:tiko/design/theme.dart';
import 'package:tiko/settings/welcome.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

  Future<void> welcome(WidgetTester t, {required bool still}) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: tikoTheme(Brightness.light),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: child!,
        ),
        home: Welcome(deps: h.deps),
      ),
    );
    await t.pump();
  }

  testWidgets('UI-1 the features move and fill the screen', (t) async {
    final handle = t.ensureSemantics();
    await welcome(t, still: false);
    final first = find.text(features.first.$2).first;
    final before = t.getTopLeft(first).dx;
    await t.pump(const Duration(seconds: 2));
    expect(t.getTopLeft(first).dx, lessThan(before));
    // Rows reach from the header to the button, with no hole between.
    final wall = t.getRect(key('marquee'));
    expect(wall.height, greaterThan(300));
    expect(t.getRect(key('samples')).top - wall.bottom, lessThan(24));
    for (final (_, name, _) in features) {
      expect(find.bySemanticsLabel(RegExp(name)), findsWidgets, reason: name);
    }
    await t.tap(key('start'));
    expect(h.store.setting('onboarded'), 'yes');
    await t.pumpWidget(const SizedBox());
    handle.dispose();
  });

  testWidgets('UI-1 with motion reduced it is a still list', (t) async {
    await welcome(t, still: true);
    await t.pumpAndSettle();
    expect(key('marquee'), findsNothing);
    expect(text(features.first.$2), findsOneWidget);
    expect(find.byType(Logo), findsOneWidget);
  });
}
