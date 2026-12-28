import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/day.dart';
import '../ui/common.dart';
import 'welcome.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final store = deps.store;
    Widget toggle(String key, String label, String name) => SwitchListTile(
      key: Key(name),
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      value: store.setting(key) == 'yes',
      onChanged: (v) => store.setSetting(key, v ? 'yes' : 'no'),
    );
    final quiet = store.setting('quiet') ?? '';
    return Screen(
      title: 'Settings',
      children: [
        const Section('How much to show'),
        Choices<String>(
          options: {for (final e in modes.entries) e.key: e.value.$1},
          value: store.setting('mode') ?? 'standard',
          onSelected: (v) => store.setSetting('mode', v!),
        ),
        const Section('Theme'),
        Choices<String>(
          options: const {'system': 'Phone', 'light': 'Light', 'dark': 'Dark'},
          value: store.setting('theme') ?? 'system',
          onSelected: (v) => store.setSetting('theme', v!),
        ),
        toggle('contrast', 'High contrast', 'contrast'),
        toggle('compact', 'Compact lists', 'compact'),
        toggle('motion', 'Reduce motion', 'motion'),
        const Section('Free time per day'),
        Choices<int>(
          options: {
            for (final h in [2, 4, 6, 8, 10]) h * 60: minutes(h * 60),
          },
          value: deps.planner.freeMinutes,
          onSelected: (v) => deps.planner.setFreeMinutes(v!),
        ),
        const Section('Quiet hours'),
        Choices<String>(
          options: const {
            '': 'Off',
            '1260-420': '21:00 to 07:00',
            '1320-420': '22:00 to 07:00',
            '1380-480': '23:00 to 08:00',
          },
          value: quiet,
          onSelected: (v) => store.setSetting('quiet', v!),
        ),
        toggle('rewards', 'Quiet rewards', 'rewards'),
        toggle('digest', 'Morning and evening summary', 'digest'),
        const Section('Keyboard'),
        const Text('N new task · / search · 1 to 4 switch tabs'),
      ],
    );
  });
}
