import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/capacity.dart';
import '../ui/common.dart';

class WhatNow extends StatefulWidget {
  const WhatNow({super.key, required this.deps});

  final Deps deps;

  @override
  State<WhatNow> createState() => _WhatNowState();
}

class _WhatNowState extends State<WhatNow> {
  int _minutes = 30;
  String _energy = '';
  String _place = '';

  @override
  Widget build(BuildContext context) => Watch(widget.deps, (context) {
    final planner = widget.deps.planner;
    final found = suggest(
      planner.open(),
      planner.day,
      minutes: _minutes,
      energy: _energy,
      place: _place,
    );
    return Screen(
      title: 'What now?',
      children: [
        const Section('I have'),
        Choices<int>(
          options: const {10: '10m', 30: '30m', 60: '1h', 180: '3h'},
          value: _minutes,
          onSelected: (v) => setState(() => _minutes = v!),
        ),
        const Section('My energy'),
        Choices<String>(
          options: const {'low': 'Low', 'high': 'High'},
          value: _energy,
          clearable: true,
          onSelected: (v) => setState(() => _energy = v ?? ''),
        ),
        const Section('I am at'),
        Choices<String>(
          options: same(['Home', 'Desk', 'Errand', 'Phone']),
          value: _place,
          clearable: true,
          onSelected: (v) => setState(() => _place = v ?? ''),
        ),
        const Section('Try'),
        if (found.isEmpty) const Empty('Nothing fits. Take the break.'),
        for (final (t, why) in found.take(3)) ...[
          TaskRow(widget.deps, t),
          Text(why.join(', '), style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  });
}
