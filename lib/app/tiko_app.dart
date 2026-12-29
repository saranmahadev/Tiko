import 'package:material_ui/material_ui.dart';

import '../design/theme.dart';
import '../lock/lock_gate.dart';
import '../settings/welcome.dart';
import '../shell/app_shell.dart';
import '../ui/common.dart';
import 'cues.dart';
import 'deps.dart';
import 'sync.dart';

class TikoApp extends StatefulWidget {
  const TikoApp({super.key, required this.deps});

  final Deps deps;

  @override
  State<TikoApp> createState() => _TikoAppState();
}

class _TikoAppState extends State<TikoApp> {
  late final _sync = PhoneSync(widget.deps);

  late final AppLifecycleListener _lifecycle;

  Deps get deps => widget.deps;

  @override
  void initState() {
    super.initState();
    deps.store.addListener(_sync.run);
    deps.listen();
    // After the first frame, so starting up is not slowed by the copy.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => deps.snapshots?.takeIfDue(),
    );
    // The day may have changed while the app was away.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        // The day may have changed while away.
        deps.store.touch();
        _sync.run();
        deps.snapshots?.takeIfDue();
      },
    );
    _sync.run();
  }

  @override
  void dispose() {
    deps.store.removeListener(_sync.run);
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    final store = deps.store;
    final contrast = store.setting('contrast') == 'yes';
    final still = store.setting('motion') == 'yes';
    final font = store.setting('font') == 'dyslexic'
        ? 'OpenDyslexic'
        : 'Manrope';
    ThemeData theme(Brightness b, bool high) =>
        tikoTheme(b, highContrast: high, still: still, font: font);
    return MaterialApp(
      title: 'Tiko',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light, contrast),
      darkTheme: theme(Brightness.dark, contrast),
      highContrastTheme: theme(Brightness.light, true),
      highContrastDarkTheme: theme(Brightness.dark, true),
      themeMode: switch (store.setting('theme')) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: still || MediaQuery.disableAnimationsOf(context),
        ),
        child: CueScope(
          cues: deps.cues,
          child: LockGate(deps: deps, child: child!),
        ),
      ),
      home: store.setting('onboarded') == 'yes'
          ? AppShell(deps: deps)
          : Welcome(deps: deps),
    );
  });
}
