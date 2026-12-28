import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';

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
    body: SafeArea(
      child: Center(
        key: Key('screen-${_tabs[_tab]}'),
        child: Text(_tabs[_tab]),
      ),
    ),
    floatingActionButton: FloatingActionButton(
      key: const Key('add'),
      tooltip: 'Add a task',
      onPressed: () {},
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
