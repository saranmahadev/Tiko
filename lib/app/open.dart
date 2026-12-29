import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/db.dart';
import '../data/key_store.dart';
import '../data/store.dart';
import '../data/vault.dart';
import '../platform/device.dart';
import 'deps.dart';

/// Opens the encrypted data on this phone.
Future<Deps> openDeps() async {
  final dir = await getApplicationSupportDirectory();
  final key = await SecureKeyStore().getOrCreateKey();
  final store = Store(SqliteDb.encrypted(p.join(dir.path, 'tiko.db'), key));
  return Deps(
    store: store,
    device: AndroidDevice(),
    snapshots: Snapshots(
      store,
      FileVault(Directory(p.join(dir.path, 'snapshots'))),
      key,
    ),
  );
}
