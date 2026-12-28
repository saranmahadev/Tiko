import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Holds the database key: 32 random bytes as 64 hex characters, created on
/// first launch and kept in the Android Keystore.
abstract class KeyStore {
  Future<String?> read();
  Future<void> write(String key);

  static final _hex = RegExp(r'^[0-9a-f]{64}$');

  static bool isValid(String key) => _hex.hasMatch(key);

  /// Returns the stored key, creating one only if none exists.
  ///
  /// A stored value that is not a key throws: replacing it would make the
  /// existing database unreadable for good.
  Future<String> getOrCreateKey() async {
    final existing = await read();
    if (existing != null) {
      if (!isValid(existing)) {
        throw StateError('stored database key is damaged');
      }
      return existing;
    }
    final key = generateKey();
    await write(key);
    return key;
  }

  static String generateKey([Random? random]) {
    final r = random ?? Random.secure();
    return List.generate(
      32,
      (_) => r.nextInt(256),
    ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}

class SecureKeyStore extends KeyStore {
  SecureKeyStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _name = 'tiko.db.key';

  @override
  Future<String?> read() => _storage.read(key: _name);

  @override
  Future<void> write(String key) => _storage.write(key: _name, value: key);
}

class MemoryKeyStore extends KeyStore {
  String? _key;

  @override
  Future<String?> read() async => _key;

  @override
  Future<void> write(String key) async => _key = key;
}
