import 'dart:convert';

import '../app/deps.dart';
import 'secret.dart';

/// PIN lock and screenshot blocking.
class Lock {
  Lock(this.deps);

  final Deps deps;

  String get _pin => deps.store.setting('lock.pin') ?? '';
  bool get enabled => _pin.isNotEmpty;
  bool get biometrics => deps.store.setting('lock.bio') == 'yes';
  bool get secure => deps.store.setting('lock.secure') == 'yes';

  /// Seconds away before asking again.
  int get after => int.tryParse(deps.store.setting('lock.after') ?? '') ?? 60;

  Future<String> _hash(String pin, List<int> salt) async {
    final key = await deriveKey(pin, salt, deps.pinRounds);
    return base64Encode(await key.extractBytes());
  }

  Future<void> setPin(String pin) async {
    final salt = randomSalt();
    deps.store.setSetting(
      'lock.pin',
      '${base64Encode(salt)}|${await _hash(pin, salt)}',
    );
  }

  Future<bool> check(String pin) async {
    final [salt, hash] = _pin.split('|');
    return await _hash(pin, base64Decode(salt)) == hash;
  }

  void disable() {
    deps.store.setSetting('lock.pin', '');
    deps.store.setSetting('lock.bio', 'no');
  }

  Future<void> setSecure(bool on) async {
    deps.store.setSetting('lock.secure', on ? 'yes' : 'no');
    await deps.device.setSecure(on);
  }
}
