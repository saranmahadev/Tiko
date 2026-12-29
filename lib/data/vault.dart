import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;

import '../domain/day.dart';
import 'backup.dart';
import 'secret.dart';
import 'store.dart';

/// Where snapshots are kept.
abstract class Vault {
  Future<List<String>> list();
  Future<void> write(String name, Uint8List bytes);
  Future<Uint8List> read(String name);
  Future<void> delete(String name);
}

class MemoryVault implements Vault {
  final _files = <String, Uint8List>{};

  @override
  Future<List<String>> list() async => _files.keys.toList();
  @override
  Future<void> write(String name, Uint8List bytes) async =>
      _files[name] = bytes;
  @override
  Future<Uint8List> read(String name) async => _files[name]!;
  @override
  Future<void> delete(String name) async => _files.remove(name);
}

class FileVault implements Vault {
  FileVault(this.dir);

  final Directory dir;

  File _file(String name) => File(p.join(dir.path, p.basename(name)));

  @override
  Future<List<String>> list() async {
    if (!await dir.exists()) return [];
    return [
      await for (final f in dir.list())
        if (f is File && !f.path.endsWith('.part')) p.basename(f.path),
    ];
  }

  @override
  Future<void> write(String name, Uint8List bytes) async {
    await dir.create(recursive: true);
    // Written aside first, so a crash leaves no half snapshot.
    final part = await _file('$name.part').writeAsBytes(bytes, flush: true);
    await part.rename(_file(name).path);
  }

  @override
  Future<Uint8List> read(String name) => _file(name).readAsBytes();
  @override
  Future<void> delete(String name) => _file(name).delete();
}

/// A daily copy of everything, encrypted with a key that stays on the phone.
/// It guards against mistakes, not against losing the phone.
///
/// Attachments never change once added, so each is kept once, in a file of
/// its own, however many snapshots refer to it.
class Snapshots {
  Snapshots(this.store, this.vault, this._key);

  final Store store;
  final Vault vault;
  final String _key;
  bool _busy = false;

  static const keep = 7;

  /// What was here before the last restore; kept apart from the daily ones.
  static const beforeRestore = 'before-restore.tiko';

  static const _blob = 'blob-';

  Future<SecretKey> _blobKey() => deriveKey(_key, utf8.encode('tiko.blob'), 1);

  /// The copy from before a restore, then the daily ones, newest first.
  Future<List<String>> list() async {
    final all = [
      for (final name in await vault.list())
        if (name.endsWith('.tiko')) name,
    ];
    return [
      if (all.contains(beforeRestore)) beforeRestore,
      ...all.where((n) => n != beforeRestore).toList()
        ..sort((a, b) => b.compareTo(a)),
    ];
  }

  Future<void> _write(String name) async {
    final kept = (await vault.list()).toSet();
    final key = await _blobKey();
    for (final id in store.db.blobIds()) {
      if (kept.contains('$_blob$id')) continue;
      await vault.write('$_blob$id', await seal(store.db.blob(id)!, key));
    }
    await vault.write(
      name,
      await makeBackup(store, _key, rounds: 1, blobs: false),
    );
  }

  Future<void> keepCurrent() => _write(beforeRestore);

  Future<void> takeIfDue() async {
    final name = 'snapshot-${dayKey(store.clock())}.tiko';
    // Nothing to copy, and an empty copy must not push a full one out.
    if (_busy || store.all('task').isEmpty) return;
    _busy = true;
    try {
      if ((await vault.list()).contains(name)) return;
      await _write(name);
      final daily = (await list()).where((n) => n != beforeRestore);
      for (final old in daily.skip(keep)) {
        await vault.delete(old);
      }
      await _dropUnused();
    } on FileSystemException {
      // A full disk must not break the app; the next start tries again.
    } finally {
      _busy = false;
    }
  }

  Future<Backup> _read(String name) async =>
      readBackup(await vault.read(name), _key);

  /// Removes attachment files that no snapshot refers to.
  Future<void> _dropUnused() async {
    final blobs = [
      for (final name in await vault.list())
        if (name.startsWith(_blob)) name,
    ];
    if (blobs.isEmpty) return;
    final used = <String>{};
    for (final name in await list()) {
      try {
        final backup = await _read(name);
        for (final file in backup.docs['file'] ?? const <Doc>[]) {
          used.add('$_blob${file['id']}');
        }
      } on BackupError {
        // A damaged snapshot says nothing, so nothing is removed.
        return;
      }
    }
    for (final name in blobs) {
      if (!used.contains(name)) await vault.delete(name);
    }
  }

  /// Changes nothing if the snapshot or one of its attachments is damaged.
  Future<void> restore(String name) async {
    final backup = await _read(name);
    final key = await _blobKey();
    final kept = (await vault.list()).toSet();
    final blobs = <String, Uint8List>{};
    for (final file in backup.docs['file'] ?? const <Doc>[]) {
      final id = file['id'] as String;
      try {
        final data =
            store.db.blob(id) ??
            (kept.contains('$_blob$id')
                ? Uint8List.fromList(
                    await open(await vault.read('$_blob$id'), key),
                  )
                : null);
        if (data != null) blobs[id] = data;
      } on SecretBoxAuthenticationError {
        throw const BackupError('An attachment in this snapshot is damaged.');
      }
    }
    await keepCurrent();
    applyBackup(store, (docs: backup.docs, blobs: blobs));
  }

  Future<void> clear() async {
    for (final name in await vault.list()) {
      await vault.delete(name);
    }
  }
}
