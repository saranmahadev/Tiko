import 'package:material_ui/material_ui.dart';

import '../domain/cue.dart';
import '../app/deps.dart';
import '../data/keys.dart';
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
      onChanged: (v) {
        deps.cues.play(Cue.tap);
        store.setSetting(key, v ? 'yes' : 'no');
      },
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
        SwitchListTile(
          key: const Key('dyslexic'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Dyslexia-friendly font'),
          value: store.setting('font') == 'dyslexic',
          onChanged: (v) => store.setSetting('font', v ? 'dyslexic' : ''),
        ),
        const Section('Free time per day'),
        Choices<int>(
          options: {
            for (final h in [2, 4, 6, 8, 10]) h * 60: minutes(h * 60),
          },
          value: deps.planner.freeMinutes,
          onSelected: (v) => deps.planner.setFreeMinutes(v!),
        ),
        const Section('Week starts on'),
        Choices<String>(
          options: const {'1': 'Monday', '6': 'Saturday', '7': 'Sunday'},
          value: store.setting('weekStart') ?? '1',
          onSelected: (v) => store.setSetting('weekStart', v!),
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
        for (final (key, label) in const [
          ('sound', 'Sounds'),
          ('haptics', 'Haptics'),
        ])
          SwitchListTile(
            key: Key(key),
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            value: store.setting(key) != 'off',
            onChanged: (v) {
              store.setSetting(key, v ? 'on' : 'off');
              deps.cues.play(Cue.complete);
            },
          ),
        toggle('rewards', 'Quiet rewards', 'rewards'),
        toggle('digest', 'Morning and evening summary', 'digest'),
        for (final (side, label, fallback) in const [
          ('right', 'Swipe right', 'today'),
          ('left', 'Swipe left', 'tomorrow'),
        ]) ...[
          Section(label),
          Choices<String>(
            options: swipeActions,
            value: store.setting('swipe.$side') ?? fallback,
            onSelected: (v) => store.setSetting('swipe.$side', v!),
          ),
        ],
        const Section('With a keyboard attached (Ctrl+K: all actions)'),
        for (final MapEntry(key: action, value: (label, fallback))
            in shortcutActions.entries)
          Link(
            label,
            value: store.setting('key.$action') ?? fallback,
            onTap: () async {
              final k = await askText(context, 'One character for $label');
              if (k == null || k.length != 1 || !context.mounted) return;
              final taken = shortcutActions.entries.any(
                (e) =>
                    e.key != action &&
                    (store.setting('key.${e.key}') ?? e.value.$2) == k,
              );
              if (taken) {
                say(context, '$k is already used.');
              } else {
                store.setSetting('key.$action', k);
              }
            },
          ),
      ],
    );
  });
}
