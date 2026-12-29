import 'dart:convert';

import '../platform/device.dart';
import 'secret.dart';
import 'store.dart';

/// PIN lock and screenshot blocking.
class Lock {
  Lock(this.store, this.device, {required this.rounds});

  final Store store;
  final Device device;

  /// How slow a PIN is to check, against guessing.
  final int rounds;

  String get _pin => store.setting('lock.pin') ?? '';
  bool get enabled => _pin.isNotEmpty;
  bool get biometrics => store.setting('lock.bio') == 'yes';
  bool get secure => store.setting('lock.secure') == 'yes';

  /// Seconds away before asking again.
  int get after => int.tryParse(store.setting('lock.after') ?? '') ?? 60;

  Future<String> _hash(String pin, List<int> salt) async {
    final key = await deriveKey(pin, salt, rounds);
    return base64Encode(await key.extractBytes());
  }

  Future<void> setPin(String pin) async {
    final salt = randomSalt();
    store.setSetting(
      'lock.pin',
      '${base64Encode(salt)}|${await _hash(pin, salt)}',
    );
  }

  Future<bool> check(String pin) async {
    final [salt, hash] = _pin.split('|');
    return await _hash(pin, base64Decode(salt)) == hash;
  }

  void disable() {
    store.setSetting('lock.pin', '');
    store.setSetting('lock.bio', 'no');
  }

  Future<void> setSecure(bool on) async {
    store.setSetting('lock.secure', on ? 'yes' : 'no');
    await device.setSecure(on);
  }
}
