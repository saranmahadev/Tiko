import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/life.dart';
import '../domain/day.dart';
import '../domain/insight.dart';
import '../ui/common.dart';

Widget _bar(BuildContext context, String label, double share, String value) =>
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label)),
              Flexible(
                child: Text(
                  value,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(value: share, minHeight: 8),
        ],
      ),
    );

class Insights extends StatelessWidget {
  const Insights({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) {
    final planner = deps.planner;
    final tasks = planner.tasks().toList();
    final weeks = weekly(tasks, planner.day);
    final most = weeks.fold(
      1,
      (m, w) => [m, w.added, w.done].reduce((a, b) => a > b ? a : b),
    );
    final time = timeByProject(planner);
    final hours = bestHours(tasks);
    final factor = planner.estimateFactor;
    return Screen(
      title: 'Insights',
      children: [
        const Section('Done against added, by week'),
        for (final (i, w) in weeks.indexed) ...[
          _bar(
            context,
            i == weeks.length - 1
                ? 'This week'
                : '${weeks.length - 1 - i} weeks ago',
            w.done / most,
            '${w.done} done, ${w.added} added',
          ),
        ],
        const Section('Time by project'),
        if (time.isEmpty)
          const Empty('Use the focus timer to see where time goes.'),
        for (final (name, m) in time.take(8))
          _bar(context, name, m / time.first.$2, minutes(m)),
        const Section('Time by area'),
        for (final (name, m) in timeByArea(planner).take(8))
          Text('$name: ${minutes(m)}'),
        const Section('Your estimates'),
        Panel(
          child: Text(
            factor == 1
                ? 'Time at least five estimated tasks to learn how you estimate.'
                : 'Tasks take ${factor.toStringAsFixed(1)}× your estimate. '
                      'The day plan already allows for it.',
          ),
        ),
        const Section('Your best hours'),
        if (hours.isEmpty) const Empty('Finish a few tasks first.'),
        for (final (h, n) in hours.take(3))
          _bar(context, clockText(h * 60), n / hours.first.$2, '$n finished'),
      ],
    );
  }
}

/// What happened, newest day first.
class LifeTimeline extends StatelessWidget {
  const LifeTimeline({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) {
    final planner = deps.planner;
    final life = Life(deps.store);
    final days = <String, List<(IconData, String)>>{};
    void add(String day, IconData icon, String text) =>
        (days[day] ??= []).add((icon, text));
    for (final (d, tasks) in planner.log()) {
      for (final t in tasks) {
        add(dayKey(d), Icons.check, t.title);
      }
    }
    for (final h in deps.store.all('habit')) {
      for (final MapEntry(:key, :value) in (h['days'] as Map).entries) {
        if ((value as int) > 0) {
          add(key as String, Icons.repeat, h['name'] as String);
        }
      }
    }
    for (final s in life.sessions()) {
      final at = DateTime.fromMillisecondsSinceEpoch(s['at'] as int);
      add(
        dayKey(at),
        Icons.timer_outlined,
        'Focused ${minutes(s['minutes'] as int)}',
      );
    }
    for (final j in deps.store.all('journal')) {
      if ((j['text'] as String).isNotEmpty) {
        add(j['id'] as String, Icons.book_outlined, j['text'] as String);
      }
    }
    final keys = days.keys.toList()..sort((a, b) => b.compareTo(a));
    return Scaffold(
      appBar: AppBar(title: const Text('Life timeline')),
      body: keys.isEmpty
          ? const Empty('Your story starts with the first thing you finish.')
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: keys.length,
              itemBuilder: (context, i) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Section(shortDay(parseDay(keys[i])!, planner.day)),
                  for (final (icon, text) in days[keys[i]]!)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(icon, size: 18),
                          const SizedBox(width: 10),
                          Expanded(child: Text(text)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class YearReview extends StatelessWidget {
  const YearReview({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) {
    final planner = deps.planner;
    final year = planner.day.year;
    final done = planner
        .tasks()
        .where((t) => t.done && t.completedAt?.year == year)
        .toList();
    final focused = Life(deps.store)
        .sessions()
        .where(
          (s) =>
              DateTime.fromMillisecondsSinceEpoch(s['at'] as int).year == year,
        )
        .fold(0, (sum, s) => sum + (s['minutes'] as int));
    // Time entered on the tasks themselves counts too.
    final spent = done.fold(0, (sum, t) => sum + t.spent);
    final months = [
      for (var m = 1; m <= 12; m++)
        done.where((t) => t.completedAt!.month == m).length,
    ];
    final best = months.reduce((a, b) => a > b ? a : b);
    final style = Theme.of(context).textTheme.headlineMedium;
    return Screen(
      title: '$year in review',
      children: [
        Text(
          '${done.length} task${done.length == 1 ? '' : 's'} finished',
          style: style,
        ),
        Text(
          '${minutes(focused > spent ? focused : spent)} focused',
          style: style,
        ),
        const Section('By month'),
        for (var m = 0; m < 12; m++)
          if (months[m] > 0)
            _bar(context, monthNames[m], months[m] / best, '${months[m]}'),
        if (timeByProject(planner).firstOrNull case final top?)
          Panel(child: Text('Most time went to ${top.$1}.')),
      ],
    );
  }
}
