import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/planner.dart';
import '../design/theme.dart';
import '../domain/day.dart';
import '../ui/kit.dart';

/// Everything the app does, as shown on the way in.
const features = [
  (Icons.add_task, 'Quick add', 'Type it, tap when'),
  (Icons.notifications_none, 'Reminders', 'Rings when you say'),
  (Icons.repeat, 'Repeats', 'Daily to yearly'),
  (Icons.wb_sunny_outlined, 'Today', 'Only what matters now'),
  (Icons.calendar_month_outlined, 'Plan', 'Week and month'),
  (Icons.auto_awesome_outlined, 'Plan my day', 'Tick and go'),
  (Icons.history, 'Catch up', 'Clear what slipped'),
  (Icons.folder_outlined, 'Lists', 'Sort your way'),
  (Icons.checklist, 'Steps', 'Break big things down'),
  (Icons.notes, 'Notes and files', 'Keep it with the task'),
  (Icons.swipe, 'Swipes', 'Finish or move'),
  (Icons.search, 'Search', 'Find it fast'),
  (Icons.widgets_outlined, 'Widget', 'On your home screen'),
  (Icons.lock_outline, 'App lock', 'PIN or fingerprint'),
  (Icons.shield_outlined, 'Backup', 'One locked file'),
  (Icons.cloud_off_outlined, 'Offline', 'No account, no internet'),
  (Icons.dark_mode_outlined, 'Dark theme', 'Easy at night'),
  (Icons.undo, 'Undo', 'Nothing lost by accident'),
];

/// First run: what Tiko does, then straight in.
class Welcome extends StatefulWidget {
  const Welcome({super.key, required this.deps});

  final Deps deps;

  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  bool _samples = false;

  void _finish() {
    final store = widget.deps.store;
    if (_samples) _addSamples(widget.deps.planner);
    store.setSetting('onboarded', 'yes');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tone = Tone.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    // Large text or a short screen: scroll the whole page instead.
    final size = MediaQuery.sizeOf(context);
    final roomy =
        !still &&
        size.height >= 600 &&
        MediaQuery.textScalerOf(context).scale(10) <= 13;

    final hero = TCard(
      hero: true,
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: tone.onHero,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(Icons.check, size: 38, color: tone.hero),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tiko',
                  style: text.displaySmall!.copyWith(color: tone.onHero),
                ),
                Text(
                  'Write it down. Get it done.',
                  style: text.bodyMedium!.copyWith(color: tone.heroMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final start = Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CheckboxListTile(
            key: const Key('samples'),
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Add a few sample tasks'),
            value: _samples,
            onChanged: (v) => setState(() => _samples = v!),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('start'),
              onPressed: _finish,
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Start'),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: roomy
            ? Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                    child: hero,
                  ),
                  const Expanded(child: _Wall()),
                  start,
                ],
              )
            : ListView(
                children: [
                  Padding(padding: const EdgeInsets.all(18), child: hero),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Group([
                      for (final (icon, name, about) in features)
                        Line(name, icon: icon, hint: about),
                    ]),
                  ),
                  start,
                ],
              ),
      ),
    );
  }
}

/// Rows of features drifting past, filling the space between the name and
/// the button. A taller screen gets more rows, so there is never a hole.
class _Wall extends StatefulWidget {
  const _Wall();

  @override
  State<_Wall> createState() => _WallState();
}

class _WallState extends State<_Wall> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 36),
  )..repeat();

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: [for (final (_, name, about) in features) '$name: $about']
        .join('. '),
    excludeSemantics: true,
    child: LayoutBuilder(
      key: const Key('marquee'),
      builder: (context, box) {
        final rows = (box.maxHeight / 82).floor().clamp(3, 8);
        return Column(
          children: [
            for (var row = 0; row < rows; row++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: _Row(
                    [
                      for (var i = 0; i < 6; i++)
                        features[(row * features.length ~/ rows + i) %
                            features.length],
                    ],
                    _run,
                    reverse: row.isOdd,
                    // Staggered, so the tiles never line up as a grid.
                    shift: row % 3 * 82,
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row(
    this.items,
    this.run, {
    required this.reverse,
    required this.shift,
  });

  static const _width = 236.0, _gap = 10.0;

  final List<(IconData, String, String)> items;
  final Animation<double> run;
  final bool reverse;
  final double shift;

  @override
  Widget build(BuildContext context) {
    final tone = Tone.of(context);
    final text = Theme.of(context).textTheme;
    final length = items.length * (_width + _gap);

    Widget card((IconData, String, String) f) => Container(
      width: _width,
      margin: const EdgeInsets.only(right: _gap),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: tone.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tone.line),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: tone.hero,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(f.$1, size: 22, color: tone.onHero),
          ),
          const SizedBox(width: 12),
          // Shrinks rather than overflows on a short row.
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(f.$2, style: text.titleMedium),
                  Text(f.$3, style: text.bodySmall),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    // Enough copies to cover a wide screen at any point of the loop.
    final strip = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var copy = 0; copy < 3; copy++)
          for (final f in items) card(f),
      ],
    );

    return ClipRect(
      child: LayoutBuilder(
        builder: (context, box) => OverflowBox(
          alignment: Alignment.centerLeft,
          minWidth: 0,
          maxWidth: double.infinity,
          minHeight: box.maxHeight,
          maxHeight: box.maxHeight,
          child: AnimatedBuilder(
            animation: run,
            builder: (context, child) => Transform.translate(
              offset: Offset(
                -shift - length * (reverse ? 1 - run.value : run.value),
                0,
              ),
              child: child,
            ),
            child: strip,
          ),
        ),
      ),
    );
  }
}

void _addSamples(Planner p) => p.store.change('Sample tasks', () {
  p.add('Tick me off to try it', {'sample': true, 'planned': dayKey(p.day)});
  p.add('Swipe me left to move me to tomorrow', {
    'sample': true,
    'planned': dayKey(p.day),
  });
  p.add('Give me a day', {'sample': true});
});
