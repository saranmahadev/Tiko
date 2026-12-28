import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/planner.dart';
import '../domain/day.dart';
import '../ui/common.dart';

const modes = {
  'simple': ('Simple', 'Tasks, dates, reminders. Nothing else on screen.'),
  'standard': ('Standard', 'Adds planning, calendar, habits and focus.'),
  'power': ('Power', 'Adds custom fields, dependencies, timeline and table.'),
};

/// First run: what Tiko is, then how much to show.
class Welcome extends StatefulWidget {
  const Welcome({super.key, required this.deps});

  final Deps deps;

  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  bool _choosing = false;
  bool _samples = false;
  String _mode = 'standard';

  void _finish() {
    final store = widget.deps.store;
    if (_samples) _addSamples(widget.deps.planner);
    store.setSetting('mode', _mode);
    store.setSetting('onboarded', 'yes');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (!_choosing) {
      return Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 96),
              Text('A day that fits.', style: text.displaySmall),
              const SizedBox(height: 16),
              const Text(
                'Tiko plans with the time you really have. It works offline, '
                'needs no account and your data stays yours.',
              ),
              const SizedBox(height: 48),
              FilledButton(
                onPressed: () => setState(() => _choosing = true),
                child: const Text('Get started'),
              ),
            ],
          ),
        ),
      );
    }
    return Screen(
      title: 'Choose your view',
      footer: FilledButton(onPressed: _finish, child: const Text('Continue')),
      children: [
        const Text('How much to show. You can change this at any time.'),
        for (final MapEntry(key: id, value: (name, about)) in modes.entries)
          Panel(
            key: Key('mode-$id'),
            dark: _mode == id,
            onTap: () => setState(() => _mode = id),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(name), Text(about)],
            ),
          ),
        CheckboxListTile(
          key: const Key('samples'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Add a few sample tasks'),
          value: _samples,
          onChanged: (v) => setState(() => _samples = v!),
        ),
      ],
    );
  }
}

void _addSamples(Planner p) => p.store.change('Sample tasks', () {
  p.add('Tick me off to try it', {
    'sample': true,
    'planned': dayKey(p.day),
    'estimate': 5,
  });
  p.add('Swipe me to move me to tomorrow', {
    'sample': true,
    'planned': dayKey(p.day),
  });
  p.add('Sort me in the inbox', {'sample': true});
});
