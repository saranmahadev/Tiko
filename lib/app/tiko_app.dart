import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../design/theme.dart';
import '../lock/lock_gate.dart';
import '../settings/welcome.dart';
import '../shell/app_shell.dart';
import 'cues.dart';
import 'deps.dart';
import 'sync.dart';
import 'widget_actions.dart';

class TikoApp extends StatefulWidget {
  const TikoApp({super.key, required this.deps});

  final Deps deps;

  @override
  State<TikoApp> createState() => _TikoAppState();
}

class _TikoAppState extends State<TikoApp> {
  late final _sync = PhoneSync(widget.deps);

  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;

  /// Redraws when the date changes under an open app.
  void _awaitMidnight() {
    _midnight?.cancel();
    final now = deps.store.clock();
    final next = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(next.difference(now) + const Duration(seconds: 1), () {
      deps.store.touch();
      _awaitMidnight();
    });
  }

  Deps get deps => widget.deps;

  /// What the app as a whole is drawn from. Changing a task changes none of
  /// it, so only the screens that show tasks rebuild.
  late final _look = ValueNotifier(_readLook());

  ({bool contrast, bool still, bool dyslexic, String theme, bool onboarded})
  _readLook() {
    final store = deps.store;
    return (
      contrast: store.setting('contrast') == 'yes',
      still: store.setting('motion') == 'yes',
      dyslexic: store.setting('font') == 'dyslexic',
      theme: store.setting('theme') ?? '',
      onboarded: store.setting('onboarded') == 'yes',
    );
  }

  void _restyle() => _look.value = _readLook();

  @override
  void initState() {
    super.initState();
    deps.store.addListener(_restyle);
    deps.store.addListener(_sync.run);
    deps.listen();
    deps.device.onWidgets(_tapped, deps.store.reload);
    // After the first frame, so starting up is not slowed by the copy.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => deps.snapshots?.takeIfDue(),
    );
    // The day may have changed while the app was away.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        // The day may have changed while away.
        deps.store.touch();
        // A sleeping phone does not count down.
        _awaitMidnight();
        _tapped();
        deps.snapshots?.takeIfDue();
      },
    );
    _awaitMidnight();
    // What was tapped while the app was closed.
    _tapped();
  }

  /// Also the way Android asks for a redraw, as at midnight.
  Future<void> _tapped() async {
    // The widget may already show the tap, so send what really happened.
    if (await applyWidgetActions(deps)) _sync.forget();
    deps.store.touch();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    deps.store.removeListener(_restyle);
    deps.store.removeListener(_sync.run);
    _look.dispose();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _look,
    builder: (context, look, _) {
      ThemeData theme(Brightness b, bool high) => tikoTheme(
        b,
        highContrast: high,
        still: look.still,
        font: look.dyslexic ? 'OpenDyslexic' : 'Manrope',
      );
      return MaterialApp(
        title: 'Tiko',
        debugShowCheckedModeBanner: false,
        theme: theme(Brightness.light, look.contrast),
        darkTheme: theme(Brightness.dark, look.contrast),
        highContrastTheme: theme(Brightness.light, true),
        highContrastDarkTheme: theme(Brightness.dark, true),
        themeMode: switch (look.theme) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        },
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations:
                look.still || MediaQuery.disableAnimationsOf(context),
          ),
          child: CueScope(
            cues: deps.cues,
            child: LockGate(deps: deps, child: child!),
          ),
        ),
        home: look.onboarded ? AppShell(deps: deps) : Welcome(deps: deps),
      );
    },
  );
}
