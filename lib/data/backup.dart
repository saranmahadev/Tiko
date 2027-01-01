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

/// A backup file is [_magic], one line of JSON saying how to make the key,
/// then the sealed bytes: the length of the records, the records as JSON, and
/// the attachments end to end.
const _magic = 'TIKO';
const _version = 1;

/// Everything in one encrypted file. Snapshots leave [blobs] out, since
/// they keep attachments beside the file.
Future<Uint8List> makeBackup(
  Store store,
  String passphrase, {
  required int rounds,
  bool blobs = true,
}) async {
  final files = [
    if (blobs)
      for (final doc in store.all('file')) doc['id'] as String,
  ];
  final data = [for (final id in files) store.db.blob(id) ?? Uint8List(0)];
  final records = utf8.encode(
    jsonEncode({
      ...everything(store),
      'blob': [
        for (final (i, id) in files.indexed) {'id': id, 'size': data[i].length},
      ],
    }),
  );
  final clear = BytesBuilder(copy: false)
    ..add((ByteData(4)..setUint32(0, records.length)).buffer.asUint8List())
    ..add(records);
  data.forEach(clear.add);
  final salt = randomSalt();
  final head = jsonEncode({
    'version': _version,
    'rounds': rounds,
    'salt': base64Encode(salt),
  });
  final sealed = await seal(
    clear.takeBytes(),
    await deriveKey(passphrase, salt, rounds),
  );
  return (BytesBuilder(copy: false)
        ..add(utf8.encode('$_magic\n$head\n'))
        ..add(sealed))
      .takeBytes();
}

typedef Backup = ({Map<String, List<Doc>> docs, Map<String, Uint8List> blobs});

/// Opens a backup without changing anything.
Future<Backup> readBackup(List<int> file, String passphrase) async {
  const notOurs = BackupError('Not a Tiko backup.');
  final next = <String, List<Doc>>{};
  final blobs = <String, Uint8List>{};
  try {
    final bytes = file is Uint8List ? file : Uint8List.fromList(file);
    final start = _magic.length + 1;
    final end = bytes.indexOf(10, start);
    if (end < 0 || utf8.decode(bytes.sublist(0, start)) != '$_magic\n') {
      throw notOurs;
    }
    final head = jsonDecode(
      utf8.decode(bytes.sublist(start, end)),
    ) as Map<String, dynamic>;
    if (head['version'] != _version) {
      throw const BackupError('This backup is from a newer Tiko.');
    }
    final rounds = head['rounds'] as int;
    // A crafted file must not keep the phone busy for hours.
    if (rounds < 1 || rounds > 2000000) throw notOurs;
    final clear = Uint8List.fromList(
      await open(
        Uint8List.sublistView(bytes, end + 1),
        await deriveKey(
          passphrase,
          base64Decode(head['salt'] as String),
          rounds,
        ),
      ),
    );
    final length = ByteData.sublistView(clear, 0, 4).getUint32(0);
    var at = 4 + length;
    final data = jsonDecode(
      utf8.decode(Uint8List.sublistView(clear, 4, at)),
    ) as Map<String, dynamic>;
    for (final MapEntry(:key, :value) in data.entries) {
      next[key] = [
        for (final d in value as List<Object?>)
          Map<String, dynamic>.from(d! as Map),
      ];
    }
    for (final b in next.remove('blob') ?? const <Doc>[]) {
      final size = b['size'] as int;
      blobs[b['id'] as String] = clear.sublist(at, at += size);
    }
    if (next.values.any((docs) => docs.any((d) => d['id'] is! String))) {
      throw const BackupError('This backup holds damaged records.');
    }
  } on BackupError {
    rethrow;
  } on SecretBoxAuthenticationError {
    throw const BackupError('Wrong passphrase, or the file is damaged.');
  } catch (_) {
    throw notOurs;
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
