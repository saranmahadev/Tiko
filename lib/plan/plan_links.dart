import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../ui/common.dart';
import 'calendar.dart';
import 'goals.dart';
import 'morning_plan.dart';
import 'rituals.dart';
import 'views.dart';
import 'what_now.dart';

List<Widget> planLinks(BuildContext context, Deps deps) {
  Widget chip(String id, String label, Widget screen) => ActionChip(
    key: Key('plan-$id'),
    label: Text(label),
    onPressed: () => push(context, screen),
  );
  return [
    Wrap(
      spacing: 8,
      children: [
        chip('morning', 'Plan my day', MorningPlan(deps: deps)),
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
        chip('timeline', 'Timeline', Timeline(deps: deps)),
        chip('table', 'Table', TableView(deps: deps)),
        chip('one', 'One thing', OneThing(deps: deps)),
      ],
    ),
  ];
}
