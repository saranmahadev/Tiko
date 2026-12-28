import 'package:material_ui/material_ui.dart';

import '../domain/day.dart';
import '../domain/reminders.dart';
import '../ui/common.dart';

/// Returns the reminder list, or null if closed.
class ReminderEditor extends StatefulWidget {
  const ReminderEditor({super.key, required this.initial});

  final List<Map<String, dynamic>> initial;

  @override
  State<ReminderEditor> createState() => _ReminderEditorState();
}

class _ReminderEditorState extends State<ReminderEditor> {
  late final _all = [...widget.initial];
  bool _persistent = false;

  void _add(Map<String, dynamic> r) =>
      setState(() => _all.add({...r, if (_persistent) 'persistent': true}));

  @override
  Widget build(BuildContext context) => Screen(
    title: 'Reminders',
    footer: FilledButton(
      onPressed: () => Navigator.pop(context, _all),
      child: const Text('Done'),
    ),
    children: [
      for (final (i, r) in _all.indexed)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(reminderLabel(r)),
          trailing: IconButton(
            tooltip: 'Remove reminder',
            icon: const Icon(Icons.close),
            onPressed: () => setState(() => _all.removeAt(i)),
          ),
        ),
      if (_all.isEmpty) const Empty('No reminders'),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Keep reminding until I respond'),
        value: _persistent,
        onChanged: (v) => setState(() => _persistent = v),
      ),
      const Section('Add'),
      Wrap(
        spacing: 8,
        children: [
          ActionChip(
            label: const Text('On the planned day, 09:00'),
            onPressed: () => _add({'from': 'planned', 'days': 0, 'at': 540}),
          ),
          ActionChip(
            label: const Text('Day before deadline, 18:00'),
            onPressed: () => _add({'from': 'deadline', 'days': 1, 'at': 1080}),
          ),
          ActionChip(
            label: const Text('Week before deadline'),
            onPressed: () => _add({'from': 'deadline', 'days': 7, 'at': 540}),
          ),
          ActionChip(
            label: const Text('Pick day and time'),
            onPressed: () async {
              final day = await pickDay(context, dayOf(DateTime.now()));
              if (day == null || !context.mounted) return;
              final time = await showTimePicker(
                context: context,
                initialTime: const TimeOfDay(hour: 9, minute: 0),
              );
              if (time != null) {
                _add({'on': dayKey(day), 'at': time.hour * 60 + time.minute});
              }
            },
          ),
        ],
      ),
    ],
  );
}
