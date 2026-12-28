import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/lock.dart';
import '../ui/common.dart';

class LockSettings extends StatelessWidget {
  const LockSettings({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final lock = Lock(deps);
    return Screen(
      title: 'App lock',
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Lock with a PIN'),
          value: lock.enabled,
          onChanged: (on) async {
            if (!on) {
              final pin = await askText(context, 'Current PIN', obscure: true);
              if (pin == null) return;
              if (await lock.check(pin)) {
                lock.disable();
              } else if (context.mounted) {
                say(context, 'That PIN is not right.');
              }
              return;
            }
            final pin = await askText(
              context,
              'New PIN, 4 digits or more',
              obscure: true,
            );
            if (pin == null || !context.mounted) return;
            if (!RegExp(r'^\d{4,12}$').hasMatch(pin)) {
              say(context, 'Use 4 to 12 digits.');
              return;
            }
            final again = await askText(
              context,
              'Repeat the PIN',
              obscure: true,
            );
            if (!context.mounted) return;
            if (again != pin) {
              say(context, 'The PINs did not match.');
              return;
            }
            await lock.setPin(pin);
          },
        ),
        if (lock.enabled) ...[
          const Section('Lock again after'),
          Choices<int>(
            options: const {0: 'At once', 60: '1 minute', 300: '5 minutes'},
            value: lock.after,
            onSelected: (v) => deps.store.setSetting('lock.after', '$v'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Unlock with fingerprint'),
            value: lock.biometrics,
            onChanged: (on) async {
              if (on && !await deps.device.biometricsAvailable()) {
                if (context.mounted) say(context, 'No fingerprint is set up.');
                return;
              }
              deps.store.setSetting('lock.bio', on ? 'yes' : 'no');
            },
          ),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Block screenshots'),
          subtitle: const Text('Also hides Tiko in the app switcher'),
          value: lock.secure,
          onChanged: lock.setSecure,
        ),
        const Text('A forgotten PIN cannot be recovered. Keep a backup.'),
      ],
    );
  });
}
