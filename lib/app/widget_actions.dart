import '../domain/day.dart';
import 'deps.dart';

/// Applies what was tapped on the home screen since last time, and says
/// whether anything was. Each is `done:<id>:<day>`, `reopen:<id>:<day>` or
/// `catchup`.
Future<bool> applyWidgetActions(Deps deps) async {
  final actions = await deps.device.takeWidgetActions();
  // The home screen is outside the app lock, so nothing there changes data.
  if (deps.lock.enabled) return actions.isNotEmpty;
  final planner = deps.planner;
  for (final action in actions) {
    final parts = action.split(':');
    if (parts.first == 'catchup') {
      planner.moveAll([for (final t in planner.overdue()) t.id], planner.today);
      continue;
    }
    if (parts.length != 3) continue;
    final task = planner.task(parts[1]);
    final date = task?.date;
    // A repeating task keeps its id, so a second tap on an old widget must
    // not finish the next one.
    if (task == null || parts[2] != (date == null ? '' : dayKey(date))) {
      continue;
    }
    if (parts.first == 'done') planner.complete(task.id);
    if (parts.first == 'reopen') planner.reopen(task.id);
  }
  return actions.isNotEmpty;
}
