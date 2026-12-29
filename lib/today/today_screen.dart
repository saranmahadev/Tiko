import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../backup/backup_screen.dart';
import '../design/theme.dart';
import '../domain/day.dart';
import '../plan/catch_up.dart';
import '../settings/settings_screen.dart';
import '../tasks/task_card.dart';
import '../ui/common.dart';
import '../ui/kit.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, required this.deps});

  final Deps deps;

  /// One gentle offer at a time: a daily summary, then a backup.
  List<Widget> _offers(BuildContext context) {
    final store = deps.store;
    final count = deps.planner.tasks().where((t) => !t.sample).length;
    final now = store.clock().millisecondsSinceEpoch;
    const month = 30 * 24 * 60 * 60 * 1000;
    bool old(String key) =>
        now - (int.tryParse(store.setting(key) ?? '') ?? 0) > month;
    Widget offer(String id, String text, VoidCallback yes, VoidCallback no) =>
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text),
              Wrap(
                children: [
                  TextButton(
                    key: Key('offer-$id-yes'),
                    onPressed: yes,
                    child: const Text('Yes'),
                  ),
                  TextButton(
                    key: Key('offer-$id-no'),
                    onPressed: no,
                    child: const Text('Not now'),
                  ),
                ],
              ),
            ],
          ),
        );
    if (count >= 3 && store.setting('digest') == null) {
      return [
        offer(
          'summary',
          'Want a short reminder of your day, morning and evening?',
          () {
            store.setSetting('digest', 'yes');
            deps.device.requestNotifications();
          },
          () => store.setSetting('digest', 'no'),
        ),
      ];
    }
    if (count >= 10 && old('lastBackup') && old('backupAsked')) {
      return [
        offer(
          'backup',
          'Your tasks are only on this phone. Save a backup?',
          () => push(context, BackupScreen(deps: deps)),
          () => store.setSetting('backupAsked', '$now'),
        ),
      ];
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final planner = deps.planner;
    final day = planner.today;
    final todo = planner.dueToday();
    final done = planner.doneOn(day).where((t) => t.parentId == null).toList();
    final overdue = planner.overdue();
    final total = todo.length + done.length;
    final text = Theme.of(context).textTheme;
    final tone = Tone.of(context);
    final allDone = todo.isEmpty && done.isNotEmpty;
    return TPage(
      title: 'Today',
      sub:
          '${weekdayNames[day.weekday - 1]}, ${day.day} '
          '${monthNames[day.month - 1]}',
      actions: [
        RoundButton(
          Icons.settings_outlined,
          'Settings',
          onTap: () => push(context, SettingsScreen(deps: deps)),
        ),
      ],
      children: [
        if (total > 0)
          TCard(
            hero: true,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  allDone
                      ? 'All done for today'
                      : '${done.length} of $total done',
                  style: text.titleLarge!.copyWith(color: tone.onHero),
                ),
                const SizedBox(height: 12),
                Bar(done.length / total, hero: true),
              ],
            ),
          ),
        if (overdue.isNotEmpty)
          TCard(
            key: const Key('catch-up'),
            onTap: () => push(context, CatchUp(deps: deps)),
            child: Row(
              children: [
                const Icon(Icons.history),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${overdue.length} overdue',
                        style: text.titleMedium,
                      ),
                      Text('Move or finish them', style: text.bodySmall),
                    ],
                  ),
                ),
                if (MediaQuery.textScalerOf(context).scale(10) <= 13)
                  Text('Catch up', style: text.labelLarge),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        if (todo.isNotEmpty) Heading('To do', trailing: '${todo.length}'),
        for (final t in todo) TaskCard(deps, t),
        if (todo.isEmpty && done.isEmpty)
          const Blank('Nothing planned yet. Tap + to add a task.'),
        if (done.isNotEmpty) Heading('Finished', trailing: '${done.length}'),
        for (final t in done) TaskCard(deps, t),
        ..._offers(context),
      ],
    );
  });
}
