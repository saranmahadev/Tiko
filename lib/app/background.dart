import 'dart:ui';

import 'package:flutter/widgets.dart';

import '../platform/device.dart';
import 'open.dart';
import 'sync.dart';
import 'widget_actions.dart';

/// Started by Android, with no screen, when a widget is tapped or the day
/// changes while the app is closed. Applies the taps, then redraws.
@pragma('vm:entry-point')
Future<void> widgetMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  try {
    final deps = await openDeps();
    try {
      await applyWidgetActions(deps);
      await PhoneSync(deps).run();
    } finally {
      deps.store.db.close();
    }
  } finally {
    // Even after a failure, so Android can let the engine go.
    await AndroidDevice().widgetDone();
  }
}
