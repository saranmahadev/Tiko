import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app/deps.dart';
import 'app/tiko_app.dart';
import 'data/db.dart';
import 'data/key_store.dart';
import 'data/planner.dart';
import 'data/store.dart';
import 'platform/device.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dir = await getApplicationSupportDirectory();
  final db = SqliteDb.encrypted(
    p.join(dir.path, 'tiko.db'),
    await SecureKeyStore().getOrCreateKey(),
  );
  final store = Store(db);
  Planner(store).emptyOldTrash();
  runApp(
    TikoApp(
      deps: Deps(store: store, device: AndroidDevice()),
    ),
  );
}
