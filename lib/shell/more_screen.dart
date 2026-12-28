import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../focus/focus_screen.dart';
import '../focus/habits.dart';
import '../focus/journal.dart';
import '../focus/routines.dart';
import '../insight/insight_screens.dart';
import '../own/data_screen.dart';
import '../plan/monthly_review.dart';
import '../own/lock_settings.dart';
import '../settings/settings_screen.dart';
import '../ui/common.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key, required this.deps});

  final Deps deps;

  @override
  Widget build(BuildContext context) => Watch(deps, (context) {
    Widget link(String id, String label, IconData icon, Widget screen) => Link(
      label,
      key: Key(id),
      icon: icon,
      onTap: () => push(context, screen),
    );
    final full = deps.mode != 'simple';
    return Screen(
      title: 'More',
      children: [
        if (full)
          link(
            'focus-timer',
            'Focus',
            Icons.timer_outlined,
            FocusScreen(deps: deps),
          ),
        if (full) link('habits', 'Habits', Icons.repeat, Habits(deps: deps)),
        if (full)
          link(
            'routines',
            'Routines',
            Icons.playlist_play,
            Routines(deps: deps),
          ),
        if (full)
          link('journal', 'Journal', Icons.book_outlined, Journal(deps: deps)),
        if (full)
          link('insights', 'Insights', Icons.insights, Insights(deps: deps)),
        if (full)
          link(
            'timeline',
            'Life timeline',
            Icons.timeline,
            LifeTimeline(deps: deps),
          ),
        if (full)
          link(
            'month',
            'Monthly review',
            Icons.event_note,
            MonthlyReview(deps: deps),
          ),
        if (full)
          link(
            'year',
            'Year in review',
            Icons.calendar_today,
            YearReview(deps: deps),
          ),
        const Section('Yours'),
        link(
          'data',
          'Your data',
          Icons.folder_outlined,
          DataScreen(deps: deps),
        ),
        link('lock', 'App lock', Icons.lock_outline, LockSettings(deps: deps)),
        link(
          'settings',
          'Settings',
          Icons.settings_outlined,
          SettingsScreen(deps: deps),
        ),
      ],
    );
  });
}
