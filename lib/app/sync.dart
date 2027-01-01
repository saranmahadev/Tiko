import 'dart:convert';

import '../data/widget_data.dart';
import '../domain/reminders.dart';
import 'deps.dart';

/// Keeps notifications and the widgets in step with the data.
class PhoneSync {
  PhoneSync(this.deps);

  final Deps deps;
  String? _sent;

  /// Sends everything again next time.
  void forget() => _sent = null;

  Future<void> run() async {
    final store = deps.store;
    final planner = deps.planner;
    // The notification shade and home screen are outside the app lock.
    final locked = (store.setting('lock.pin') ?? '').isNotEmpty;
    final next = [
      ...notices(
        planner.tasks(),
        store.clock(),
        quiet: quietHours(store.setting('quiet')),
        hideTitles: locked,
      ),
      if (store.setting('digest') == 'yes')
        ...digests(planner.tasks(), store.clock()),
    ];
    final widgets = jsonEncode(widgetData(planner, locked: locked));
    final state = [
      for (final n in next) '${n.id}${n.at}${n.title}${n.body}',
      widgets,
    ].join('\n');
    if (state == _sent) return;
    _sent = state;
    try {
      await deps.device.schedule(next);
      await deps.device.updateWidgets(widgets);
    } catch (_) {
      // The phone refused; the next change tries again.
      _sent = null;
    }
  }
}
