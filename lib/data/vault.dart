import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../domain/day.dart';
import 'backup.dart';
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
        if (f is File && f.path.endsWith('.tiko')) p.basename(f.path),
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
class Snapshots {
  Snapshots(this.store, this.vault, this._key);

  final Store store;
  final Vault vault;
  final String _key;
  bool _busy = false;

  static const keep = 7;

  /// What was here before the last restore; kept apart from the daily ones.
  static const beforeRestore = 'before-restore.tiko';

  /// The copy from before a restore, then the daily ones, newest first.
  Future<List<String>> list() async {
    final all = await vault.list();
    return [
      if (all.contains(beforeRestore)) beforeRestore,
      ...all.where((n) => n != beforeRestore).toList()
        ..sort((a, b) => b.compareTo(a)),
    ];
  }

  Future<void> keepCurrent() async =>
      vault.write(beforeRestore, await makeBackup(store, _key, rounds: 1));

  Future<void> takeIfDue() async {
    final name = 'snapshot-${dayKey(store.clock())}.tiko';
    if (_busy || (await vault.list()).contains(name)) return;
    // Nothing to copy, and an empty copy must not push a full one out.
    if (store.all('task').isEmpty) return;
    _busy = true;
    try {
      await vault.write(name, await makeBackup(store, _key, rounds: 1));
      final daily = (await list()).where((n) => n != beforeRestore);
      for (final old in daily.skip(keep)) {
        await vault.delete(old);
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> restore(String name) async {
    final backup = await readBackup(await vault.read(name), _key);
    await keepCurrent();
    applyBackup(store, backup);
  }

  Future<void> clear() async {
    for (final name in await vault.list()) {
      await vault.delete(name);
    }
  }
}
