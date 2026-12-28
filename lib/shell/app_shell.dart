import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../capture/add_sheet.dart';
import '../dates/upcoming_screen.dart';
import '../tasks/lists_screen.dart';
import '../tasks/today_screen.dart';
import '../ui/common.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.deps});

  final Deps deps;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _tabs = ['Today', 'Plan', 'Lists', 'More'];
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: KeyedSubtree(
      key: Key('screen-${_tabs[_tab]}'),
      child: switch (_tab) {
        0 => TodayScreen(deps: widget.deps),
        1 => UpcomingScreen(deps: widget.deps),
        2 => ListsScreen(deps: widget.deps),
        _ => Screen(title: _tabs[_tab], children: const []),
      },
    ),
    floatingActionButton: FloatingActionButton(
      key: const Key('add'),
      tooltip: 'Add a task',
      onPressed: () => showAddSheet(context, widget.deps),
      child: const Icon(Icons.add),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (i) => setState(() => _tab = i),
      destinations: [
        for (final t in _tabs)
          NavigationDestination(
            key: Key('tab-$t'),
            icon: const Icon(Icons.circle_outlined),
            label: t,
          ),
      ],
    ),
  );
}
