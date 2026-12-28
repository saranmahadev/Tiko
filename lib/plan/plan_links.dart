import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../ui/common.dart';
import 'calendar.dart';
import 'goals.dart';
import 'morning_plan.dart';
import 'rituals.dart';
import 'suggested_day.dart';
import 'views.dart';
import 'what_now.dart';

List<Widget> planLinks(BuildContext context, Deps deps) {
  Widget chip(String id, String label, Widget screen) => ActionChip(
    key: Key('plan-$id'),
    label: Text(label),
    onPressed: () => push(context, screen),
  );
  if (deps.mode == 'simple') return const [];
  return [
    Wrap(
      spacing: 8,
      children: [
        chip('morning', 'Plan my day', MorningPlan(deps: deps)),
        chip('suggest', 'Suggest a day', SuggestedDay(deps: deps)),
        chip('now', 'What now?', WhatNow(deps: deps)),
        chip('calendar', 'Calendar', Calendar(deps: deps)),
        chip('shutdown', 'Shutdown', Shutdown(deps: deps)),
        chip('review', 'Weekly review', WeeklyReview(deps: deps)),
        chip('goals', 'Goals', Goals(deps: deps)),
      ],
    ),
    const Section('Views'),
    Wrap(
      spacing: 8,
      children: [
        chip('board', 'Board', Board(deps: deps)),
        chip('matrix', 'Matrix', Matrix(deps: deps)),
        if (deps.mode == 'power') ...[
          chip('timeline', 'Timeline', Timeline(deps: deps)),
          chip('table', 'Table', TableView(deps: deps)),
        ],
        chip('one', 'One thing', OneThing(deps: deps)),
      ],
    ),
  ];
}
