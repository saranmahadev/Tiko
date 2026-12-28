import 'dart:math';

import 'package:cryptography/cryptography.dart';

List<int> randomSalt() {
  final r = Random.secure();
  return List.generate(16, (_) => r.nextInt(256));
}

/// A key from a passphrase or PIN.
Future<SecretKey> deriveKey(String secret, List<int> salt, int rounds) =>
    Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: rounds,
      bits: 256,
    ).deriveKeyFromPassword(password: secret, nonce: salt);
