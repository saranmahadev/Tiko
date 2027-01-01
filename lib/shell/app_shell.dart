import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../capture/add_sheet.dart';
import '../design/theme.dart';
import '../domain/day.dart';
import '../domain/edit.dart';
import '../lists/lists_screen.dart';
import '../plan/plan_screen.dart';
import '../search/search_screen.dart';
import '../tasks/task_screen.dart';
import '../today/today_screen.dart';
import '../ui/common.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.deps});

  final Deps deps;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _tabs = [
    ('Today', Icons.wb_sunny_outlined),
    ('Plan', Icons.calendar_today_outlined),
    ('Lists', Icons.format_list_bulleted),
    ('Search', Icons.search),
  ];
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
    if (action == 'today') {
      Navigator.of(context).popUntil((r) => r.isFirst);
      setState(() => _tab = 0);
    } else if (action == 'add') {
      _add();
    } else if (action == 'plan') {
      setState(() => _tab = 1);
    } else if (action == 'add:tomorrow') {
      showAddSheet(
        context,
        widget.deps,
        day: addDays(widget.deps.planner.today, 1),
      );
    } else if (action.startsWith('task:')) {
      final id = action.substring('task:'.length);
      if (widget.deps.planner.task(id) != null) {
        unawaited(push(context, TaskScreen(deps: widget.deps, id: id)));
      }
    } else if (action.startsWith('share:')) {
      _add(action.substring('share:'.length));
    }
  }

  /// Added from Today, a task is for today; shared text is not.
  void _add([String? text]) => showAddSheet(
    context,
    widget.deps,
    initial: text,
    day: _tab == 0 && text == null ? widget.deps.planner.today : null,
  );

  @override
  Widget build(BuildContext context) {
    final tone = Tone.of(context);
    final scheme = Theme.of(context).colorScheme;

    Widget tab(int i) {
      final (name, icon) = _tabs[i];
      final on = _tab == i;
      final color = on ? tone.onHero : tone.heroMuted;
      return Expanded(
        child: Semantics(
          selected: on,
          button: true,
          child: InkResponse(
            key: Key('tab-$name'),
            onTap: () {
              widget.deps.cues.play(Cue.tap);
              setState(() => _tab = i);
            },
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 23),
                const SizedBox(height: 2),
                // The bar has a fixed height, so large text shrinks to fit.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name,
                    style: Theme.of(context).textTheme.bodySmall!.copyWith(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      extendBody: false,
      body: KeyedSubtree(
        key: Key('screen-${_tabs[_tab].$1}'),
        child: switch (_tab) {
          0 => TodayScreen(deps: widget.deps),
          1 => PlanScreen(deps: widget.deps),
          2 => ListsScreen(deps: widget.deps),
          _ => SearchScreen(deps: widget.deps),
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 6, 14, 10),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          height: 70,
          decoration: BoxDecoration(
            color: tone.nav,
            borderRadius: BorderRadius.circular(36),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Row(
              children: [
                tab(0),
                tab(1),
                IconButton(
                  key: const Key('add'),
                  tooltip: 'Add a task',
                  onPressed: _add,
                  icon: const Icon(Icons.add, size: 30),
                  style: IconButton.styleFrom(
                    backgroundColor: tone.onHero,
                    foregroundColor: scheme.brightness == Brightness.light
                        ? scheme.onSurface
                        : scheme.surface,
                    minimumSize: const Size(56, 56),
                  ),
                ),
                tab(2),
                tab(3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
