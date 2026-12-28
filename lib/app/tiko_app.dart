import 'package:material_ui/material_ui.dart';

import '../design/theme.dart';
import '../own/lock_gate.dart';
import '../shell/app_shell.dart';
import 'deps.dart';

class TikoApp extends StatelessWidget {
  const TikoApp({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Tiko',
    debugShowCheckedModeBanner: false,
    theme: tikoTheme(Brightness.light),
    darkTheme: tikoTheme(Brightness.dark),
    builder: (context, child) => LockGate(deps: deps, child: child!),
    home: AppShell(deps: deps),
  );
}
