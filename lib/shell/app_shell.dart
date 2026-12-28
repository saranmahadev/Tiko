import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/cue.dart';
import '../app/deps.dart';
import '../capture/add_sheet.dart';
import '../data/keys.dart';
import '../dates/upcoming_screen.dart';
import '../organise/palette.dart';
import '../organise/search_screen.dart';
import '../tasks/lists_screen.dart';
import '../tasks/today_screen.dart';
import '../ui/common.dart';
import 'more_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.deps});

  final Deps deps;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _tabs = {
    'Today': Icons.wb_sunny_outlined,
    'Plan': Icons.calendar_month_outlined,
    'Lists': Icons.list_alt,
    'More': Icons.more_horiz,
  };
  int _tab = 0;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        setState(() {}); // A new day shows a new Today.
        _launched();
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _launched());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Acts on a shortcut, tile, widget or shared text.
  Future<void> _launched() async {
    final action = await widget.deps.device.takeLaunchAction();
    if (action == null || !mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    if (action == 'today') {
      setState(() => _tab = 0);
    } else if (action == 'add') {
      _add();
    } else if (action.startsWith('share:')) {
      _add(action.substring('share:'.length));
    }
  }

  /// Added from Today, a task is planned for today; shared text is not.
  void _add([String? text]) => showAddSheet(
    context,
    widget.deps,
    initial: text,
    today: _tab == 0 && text == null,
  );

  @override
  Widget build(BuildContext context) {
    final names = _tabs.keys.toList();
    void act(String action) {
      switch (action) {
        case 'add':
          _add();
        case 'search':
          push(context, SearchScreen(deps: widget.deps));
        default:
          setState(
            () => _tab = ['today', 'plan', 'lists', 'more'].indexOf(action),
          );
      }
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
            push(context, Palette(deps: widget.deps)),
        for (final MapEntry(key: action, value: (_, fallback))
            in shortcutActions.entries)
          CharacterActivator(
            widget.deps.store.setting('key.$action') ?? fallback,
          ): () =>
              act(action),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: KeyedSubtree(
            key: Key('screen-${names[_tab]}'),
            child: switch (_tab) {
              0 => TodayScreen(deps: widget.deps),
              1 => UpcomingScreen(deps: widget.deps),
              2 => ListsScreen(deps: widget.deps),
              _ => MoreScreen(deps: widget.deps),
            },
          ),
          floatingActionButton: FloatingActionButton(
            key: const Key('add'),
            tooltip: 'Add a task',
            onPressed: _add,
            child: const Icon(Icons.add),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) {
              widget.deps.cues.play(Cue.tap);
              setState(() => _tab = i);
            },
            destinations: [
              for (final MapEntry(key: name, value: icon) in _tabs.entries)
                NavigationDestination(
                  key: Key('tab-$name'),
                  icon: Icon(icon),
                  label: name,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
