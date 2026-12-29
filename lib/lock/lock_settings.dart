import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/lock.dart';
import '../ui/common.dart';
import '../ui/kit.dart';

class LockSettings extends StatelessWidget {
  const LockSettings({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final lock = deps.lock;
    return TPage(
      title: 'App lock',
      sub: 'A forgotten PIN cannot be recovered',
      children: [
        SwitchListTile(
          title: const Text('Lock with a PIN'),
          value: lock.enabled,
          onChanged: (on) async {
            if (!on) {
              final pin = await askText(context, 'Current PIN', obscure: true);
              if (pin == null) return;
              final result = await lock.attempt(pin);
              if (result == PinResult.right) {
                lock.disable();
              } else if (context.mounted) {
                say(
                  context,
                  result == PinResult.wait
                      ? 'Too many tries. Wait a moment.'
                      : 'That PIN is not right.',
                );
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
          const Heading('Lock again after'),
          Wrap(
            spacing: 8,
            children: [
              for (final (seconds, label) in const [
                (0, 'At once'),
                (60, '1 minute'),
                (300, '5 minutes'),
              ])
                Pill(
                  label,
                  on: lock.after == seconds,
                  onTap: () => deps.store.setSetting('lock.after', '$seconds'),
                ),
            ],
          ),
          SwitchListTile(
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
          title: const Text('Block screenshots'),
          subtitle: const Text('Also hides Tiko in the app switcher'),
          value: lock.secure,
          onChanged: lock.setSecure,
        ),
        const Blank('Keep a backup, in case you forget the PIN.'),
      ],
    );
  });
}
