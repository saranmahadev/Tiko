import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/life.dart';
import '../domain/day.dart';
import '../ui/common.dart';

/// What the month held, and a note about where to go.
class MonthlyReview extends StatefulWidget {
  const MonthlyReview({super.key, required this.deps});

  final Deps deps;

  @override
  State<MonthlyReview> createState() => _MonthlyReviewState();
}

class _MonthlyReviewState extends State<MonthlyReview> {
  late final _planner = widget.deps.planner;
  late final _id = dayKey(_planner.day).substring(0, 7);
  late String _note =
      widget.deps.store.get('review', _id)?['text'] as String? ?? '';

  @override
  Widget build(BuildContext context) => Guard(
    dirty: () =>
        _note.trim() !=
        (widget.deps.store.get('review', _id)?['text'] as String? ?? ''),
    child: _screen(context),
  );

  Widget _screen(BuildContext context) {
    final day = _planner.day;
    bool inMonth(DateTime? d) =>
        d != null && d.year == day.year && d.month == day.month;
    final tasks = _planner.tasks().toList();
    final done = tasks.where((t) => t.done && inMonth(t.completedAt)).length;
    final added = tasks.where((t) => inMonth(t.createdAt)).length;
    final life = Life(widget.deps.store);
    final focused = life
        .sessions()
        .where(
          (s) => inMonth(DateTime.fromMillisecondsSinceEpoch(s['at'] as int)),
        )
        .fold(0, (sum, s) => sum + (s['minutes'] as int));
    final moods = [
      for (final j in widget.deps.store.all('journal'))
        if (inMonth(parseDay(j['id'])) && j['mood'] != null) j['mood'] as int,
    ];
    return Screen(
      title: monthNames[day.month - 1],
      footer: FilledButton(
        key: const Key('save'),
        onPressed: () {
          widget.deps.store.put('review', {'id': _id, 'text': _note.trim()});
          Navigator.pop(context);
        },
        child: const Text('Save review'),
      ),
      children: [
        Text(
          '$done task${done == 1 ? '' : 's'} finished',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        Text('$added added, ${minutes(focused)} focused'),
        if (moods.isNotEmpty)
          Text(
            'Average mood ${(moods.reduce((a, b) => a + b) / moods.length).toStringAsFixed(1)} of 5',
          ),
        if (widget.deps.store.all('habit').isNotEmpty) const Section('Habits'),
        for (final h in widget.deps.store.all('habit'))
          Text('${h['name']}: ${(life.rate(h) * 100).round()}%'),
        if (widget.deps.store.all('goal').isNotEmpty) const Section('Goals'),
        for (final g in widget.deps.store.all('goal'))
          Text('${g['name']}: ${(_planner.goalShare(g) * 100).round()}%'),
        const Section('Direction for next month'),
        TextFormField(
          key: const Key('month-note'),
          initialValue: _note,
          minLines: 3,
          maxLines: null,
          decoration: const InputDecoration(labelText: 'Keep, change, stop'),
          onChanged: (v) => _note = v,
        ),
      ],
    );
  }
}
