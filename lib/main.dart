import 'package:material_ui/material_ui.dart';

import 'app/licences.dart';
import 'app/open.dart';
import 'app/tiko_app.dart';

// Android starts this one for the widgets, so it must be compiled in.
export 'app/background.dart' show widgetMain;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerAppLicences();
  try {
    final deps = await openDeps();
    deps.planner
      ..emptyTrash()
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
