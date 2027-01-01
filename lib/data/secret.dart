import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

List<int> randomSalt() {
  final r = Random.secure();
  return List.generate(16, (_) => r.nextInt(256));
}

/// Below this many rounds a key is made too fast to be worth another isolate.
const _quickRounds = 10000;

/// A key from a passphrase or PIN. Slow on purpose, so it runs off the UI
/// thread.
Future<SecretKey> deriveKey(String secret, List<int> salt, int rounds) async =>
    SecretKey(
      rounds < _quickRounds
          ? await _derive(secret, salt, rounds)
          : await _deriveElsewhere(secret, salt, rounds),
    );

// Apart from [deriveKey], so the closure sent across holds only these three.
Future<List<int>> _deriveElsewhere(String secret, List<int> salt, int rounds) =>
    Isolate.run(() => _derive(secret, salt, rounds));

Future<List<int>> _derive(String secret, List<int> salt, int rounds) async {
  final key = await Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: rounds,
    bits: 256,
  ).deriveKeyFromPassword(password: secret, nonce: salt);
  return key.extractBytes();
}
