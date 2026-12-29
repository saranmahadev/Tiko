import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:tiko/app/deps.dart';
import 'package:tiko/app/tiko_app.dart';
import 'package:tiko/data/db.dart';
import 'package:tiko/data/store.dart';
import 'package:tiko/data/vault.dart';

import 'fake_device.dart';

/// Monday, 28 December 2026, as on the design boards.
final testNow = DateTime(2026, 12, 28, 9, 30);

class Harness {
  Harness({DateTime? now}) : now = now ?? testNow {
    var n = 0;
    db = SqliteDb(sqlite3.openInMemory());
    store = Store(db, clock: () => this.now, newId: () => 'id${n++}');
    deps = Deps(store: store, device: device, pinRounds: 10);
  }

  DateTime now;
  final device = FakeDevice();
  late final SqliteDb db;
  late final Store store;
  late Deps deps;

  void useSnapshots(Snapshots s) =>
      deps = Deps(store: store, device: device, pinRounds: 10, snapshots: s);

  Future<void> start(WidgetTester tester, {bool onboarded = true}) async {
    WidgetController.hitTestWarningShouldBeFatal = true;
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    if (onboarded) store.setSetting('onboarded', 'yes');
    // The welcome screen never stops moving, so nothing would settle.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(TikoApp(deps: deps));
    await tester.pumpAndSettle();
  }
}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  // Lists build lazily, so scroll until the widget exists.
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
  }
  await tester.ensureVisible(finder.first);
  await tester.pump();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}
