import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app/deps.dart';
import 'app/tiko_app.dart';
import 'data/db.dart';
import 'data/key_store.dart';
import 'data/store.dart';
import 'platform/device.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final dir = await getApplicationSupportDirectory();
    final db = SqliteDb.encrypted(
      p.join(dir.path, 'tiko.db'),
      await SecureKeyStore().getOrCreateKey(),
    );
    final deps = Deps(store: Store(db), device: AndroidDevice());
    deps.planner.emptyOldTrash();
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
