import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'secret.dart';
import 'store.dart';

/// The file is not a backup this app can read with that passphrase.
class BackupError implements Exception {
  const BackupError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The app lock belongs to the phone, not to the records.
bool deviceOnly(String kind, String id) =>
    kind == 'setting' && id.startsWith('lock.');

final _cipher = AesGcm.with256bits();

/// Everything, as one map of kind to documents.
Map<String, List<Doc>> everything(Store store) => {
  for (final kind in store.kinds)
    kind: [
      for (final doc in store.all(kind))
        if (!deviceOnly(kind, doc['id'] as String)) doc,
    ],
};

/// Larger than this, encryption would be felt on the UI thread.
const _large = 256 * 1024;

/// Encrypts [bytes] for [open] to read back with the same [key].
Future<Uint8List> seal(List<int> bytes, SecretKey key) =>
    bytes.length < _large ? _seal(bytes, key) : _sealElsewhere(bytes, key);

Future<Uint8List> _sealElsewhere(List<int> bytes, SecretKey key) =>
    Isolate.run(() => _seal(bytes, key));

Future<Uint8List> _seal(List<int> bytes, SecretKey key) async =>
    (await _cipher.encrypt(bytes, secretKey: key)).concatenation();

/// Throws [SecretBoxAuthenticationError] on a wrong key or altered bytes.
Future<List<int>> open(List<int> sealed, SecretKey key) =>
    sealed.length < _large ? _open(sealed, key) : _openElsewhere(sealed, key);

Future<List<int>> _openElsewhere(List<int> sealed, SecretKey key) =>
    Isolate.run(() => _open(sealed, key));

Future<List<int>> _open(List<int> sealed, SecretKey key) => _cipher.decrypt(
  SecretBox.fromConcatenation(
    sealed,
    nonceLength: _cipher.nonceLength,
    macLength: _cipher.macAlgorithm.macLength,
  ),
  secretKey: key,
);

/// Everything in one encrypted file. Snapshots leave [blobs] out, since
/// they keep attachments beside the file.
Future<Uint8List> makeBackup(
  Store store,
  String passphrase, {
  required int rounds,
  bool blobs = true,
}) async {
  final salt = randomSalt();
  final sealed = await seal(
    utf8.encode(
      jsonEncode({
        ...everything(store),
        if (blobs)
          'blob': [
            for (final id in store.db.blobIds())
              {'id': id, 'data': base64Encode(store.db.blob(id)!)},
          ],
      }),
    ),
    await deriveKey(passphrase, salt, rounds),
  );
  return utf8.encode(
    jsonEncode({
      'tiko': 1,
      'rounds': rounds,
      'salt': base64Encode(salt),
      'data': base64Encode(sealed),
    }),
  );
}

typedef Backup = ({Map<String, List<Doc>> docs, Map<String, Uint8List> blobs});

/// Opens a backup without changing anything.
Future<Backup> readBackup(List<int> file, String passphrase) async {
  final Map<String, List<Doc>> next;
  final blobs = <String, Uint8List>{};
  try {
    final head = jsonDecode(utf8.decode(file)) as Map<String, dynamic>;
    if (head['tiko'] != 1) {
      throw const BackupError('Not a Tiko backup, or from a newer Tiko.');
    }
    final rounds = head['rounds'] as int;
    // A crafted file must not keep the phone busy for hours.
    if (rounds < 1 || rounds > 2000000) {
      throw const BackupError('Not a Tiko backup.');
    }
    final clear = await open(
      base64Decode(head['data'] as String),
      await deriveKey(passphrase, base64Decode(head['salt'] as String), rounds),
    );
    final data = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
    next = {
      for (final MapEntry(:key, :value) in data.entries)
        key: [
          for (final d in value as List) Map<String, dynamic>.from(d as Map),
        ],
    };
    for (final b in next.remove('blob') ?? const <Doc>[]) {
      blobs[b['id'] as String] = base64Decode(b['data'] as String);
    }
  } on BackupError {
    rethrow;
  } on SecretBoxAuthenticationError {
    throw const BackupError('Wrong passphrase, or the file is damaged.');
  } catch (_) {
    throw const BackupError('Not a Tiko backup.');
  }
  return (docs: next, blobs: blobs);
}

/// Replaces all records with the backup's.
void applyBackup(Store store, Backup backup) {
  final (docs: next, :blobs) = backup;
  // This phone's lock stays.
  final keep = [
    for (final doc in store.all('setting'))
      if (deviceOnly('setting', doc['id'] as String)) doc,
  ];
  store.replaceAll({
    ...next,
    'setting': [...?next['setting'], ...keep],
  }, blobs: blobs);
}
