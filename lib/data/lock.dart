import 'dart:convert';

import '../platform/device.dart';
import 'secret.dart';
import 'store.dart';

/// What came of trying a PIN.
enum PinResult { right, wrong, wait }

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

  static const _tries = 5;
  static const _pause = Duration(seconds: 30);

  /// Checks [pin], making guessing slow. The count is stored, so starting the
  /// app again does not reset it.
  Future<PinResult> attempt(String pin) async {
    final now = store.clock().millisecondsSinceEpoch;
    final until = int.tryParse(store.setting('lock.until') ?? '') ?? 0;
    // A wait longer than the pause means the clock was moved; start afresh.
    if (until > now && until - now <= _pause.inMilliseconds) {
      return PinResult.wait;
    }
    // Counted before the slow check, so closing the app cannot skip it.
    final misses = (int.tryParse(store.setting('lock.misses') ?? '') ?? 0) + 1;
    store.setSetting('lock.misses', '${misses % _tries}');
    if (misses >= _tries) {
      store.setSetting('lock.until', '${now + _pause.inMilliseconds}');
    }
    final [salt, hash] = _pin.split('|');
    if (await _hash(pin, base64Decode(salt)) != hash) return PinResult.wrong;
    _forgetTries();
    return PinResult.right;
  }

  void _forgetTries() {
    store.setSetting('lock.misses', '0');
    store.setSetting('lock.until', '0');
  }

  void disable() {
    _forgetTries();
    store.setSetting('lock.pin', '');
    store.setSetting('lock.bio', 'no');
  }

  Future<void> setSecure(bool on) async {
    store.setSetting('lock.secure', on ? 'yes' : 'no');
    await device.setSecure(on);
  }
}
