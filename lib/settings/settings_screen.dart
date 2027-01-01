import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../backup/backup_screen.dart';
import '../domain/day.dart';
import '../domain/edit.dart';
import '../lock/lock_settings.dart';
import '../ui/common.dart';
import '../ui/kit.dart';

/// Where site/ is published. The browser opens it; Tiko has no network
/// permission.
const _site = 'tiko.saranmahadev.in';
const _policy = 'tiko.saranmahadev.in/privacy.html';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.deps});

  final Deps deps;

  static const _quiet = '1320-420';

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final store = deps.store;

    Widget toggle(
      String name,
      IconData icon,
      String label,
      bool value,
      ValueChanged<bool> set, [
      String? hint,
    ]) => SwitchListTile(
      key: Key(name),
      secondary: Icon(icon),
      title: Text(label),
      subtitle: hint == null ? null : Text(hint),
      value: value,
      onChanged: (v) {
        set(v);
        deps.cues.play(Cue.tap);
      },
    );

    final quiet = store.setting('quiet') ?? '';
    final last = int.tryParse(store.setting('lastBackup') ?? '');
    final days = last == null
        ? null
        : daysBetween(
            DateTime.fromMillisecondsSinceEpoch(last),
            deps.planner.today,
          );
    return TPage(
      title: 'Settings',
      children: [
        const Heading('Reminders'),
        Group([
          toggle(
            'digest',
            Icons.wb_sunny_outlined,
            'Daily summary',
            store.setting('digest') == 'yes',
            (v) {
              store.setSetting('digest', v ? 'yes' : 'no');
              if (v) askToRing(context, deps);
            },
            'Morning and evening',
          ),
          toggle(
            'quiet',
            Icons.nightlight_outlined,
            'Quiet hours',
            quiet.isNotEmpty,
            (v) => store.setSetting('quiet', v ? _quiet : ''),
            '22:00 to 07:00',
          ),
        ]),
        const Heading('Look and feel'),
        TCard(
          padding: const EdgeInsets.all(8),
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'light', label: Text('Light')),
              ButtonSegment(value: 'dark', label: Text('Dark')),
              ButtonSegment(value: 'system', label: Text('Phone')),
            ],
            selected: {store.setting('theme') ?? 'system'},
            onSelectionChanged: (v) => store.setSetting('theme', v.first),
          ),
        ),
        Group([
          toggle(
            'contrast',
            Icons.contrast,
            'High contrast',
            store.setting('contrast') == 'yes',
            (v) => store.setSetting('contrast', v ? 'yes' : 'no'),
          ),
          toggle(
            'dyslexic',
            Icons.text_fields,
            'Dyslexia-friendly font',
            store.setting('font') == 'dyslexic',
            (v) => store.setSetting('font', v ? 'dyslexic' : ''),
          ),
          toggle(
            'motion',
            Icons.animation,
            'Reduce motion',
            store.setting('motion') == 'yes',
            (v) => store.setSetting('motion', v ? 'yes' : 'no'),
          ),
          toggle(
            'sound',
            Icons.volume_up_outlined,
            'Sounds',
            store.setting('sound') != 'off',
            (v) => store.setSetting('sound', v ? 'on' : 'off'),
          ),
          toggle(
            'haptics',
            Icons.vibration,
            'Vibration',
            store.setting('haptics') != 'off',
            (v) => store.setSetting('haptics', v ? 'on' : 'off'),
          ),
        ]),
        const Heading('Privacy and data'),
        Group([
          Line(
            'App lock',
            icon: Icons.lock_outline,
            value: deps.lock.enabled ? 'On' : 'Off',
            onTap: () => push(context, LockSettings(deps: deps)),
          ),
          Line(
            'Backup and restore',
            icon: Icons.shield_outlined,
            value: switch (days) {
              null => 'Never',
              0 => 'Today',
              1 => '1 day ago',
              _ => '$days days ago',
            },
            onTap: () => push(context, BackupScreen(deps: deps)),
          ),
          Line(
            'Privacy policy',
            icon: Icons.policy_outlined,
            hint: 'At $_site',
            onTap: () => deps.device.openLink('https://$_policy'),
          ),
          Line(
            'Open-source licences',
            icon: Icons.description_outlined,
            onTap: () =>
                showLicensePage(context: context, applicationName: 'Tiko'),
          ),
        ]),
      ],
    );
  });
}
