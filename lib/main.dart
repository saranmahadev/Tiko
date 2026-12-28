import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app/deps.dart';
import 'app/tiko_app.dart';
import 'data/db.dart';
import 'data/key_store.dart';
import 'data/store.dart';
import 'data/vault.dart';
import 'platform/device.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final dir = await getApplicationSupportDirectory();
    final key = await SecureKeyStore().getOrCreateKey();
    final db = SqliteDb.encrypted(p.join(dir.path, 'tiko.db'), key);
    final store = Store(db);
    final deps = Deps(
      store: store,
      device: AndroidDevice(),
      snapshots: Snapshots(
        store,
        FileVault(Directory(p.join(dir.path, 'snapshots'))),
        key,
      ),
    );
    deps.planner
      ..emptyOldTrash()
      ..dropOrphans();
    runApp(TikoApp(deps: deps));
  } catch (_) {
    // The error may name paths or keys, so it is not shown.
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'Tiko could not open your data. Restart the phone and try '
                'again. Nothing has been deleted.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
