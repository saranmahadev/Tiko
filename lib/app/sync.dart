import '../domain/reminders.dart';
import 'deps.dart';

Quiet? quietHours(String? setting) {
  final parts = setting?.split('-');
  if (parts == null || parts.length != 2) return null;
  return (from: int.parse(parts[0]), to: int.parse(parts[1]));
}

/// Keeps notifications and the widget in step with the data.
class PhoneSync {
  PhoneSync(this.deps);

  final Deps deps;
  String? _sent;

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
    final lines = locked
        ? <String>[]
        : [
            for (final t in [
              ...planner.today(evening: false),
              ...planner.today(evening: true),
            ].take(5))
              t.title,
          ];
    final state = [
      for (final n in next) '${n.id}${n.at}${n.title}${n.body}',
      ...lines,
    ].join('\n');
    if (state == _sent) return;
    final first = _sent == null;
    _sent = state;
    await deps.device.schedule(next);
    await deps.device.updateWidget(lines);
    // Asked when the first reminder is set, not at first launch.
    if (next.isNotEmpty && store.setting('asked') != 'yes' && !first) {
      store.setSetting('asked', 'yes');
      await deps.device.requestNotifications();
    }
  }
}
