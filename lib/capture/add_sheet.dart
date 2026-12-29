import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/day.dart';
import '../tasks/pickers.dart';
import '../tasks/task_card.dart';
import '../ui/common.dart';
import '../ui/kit.dart';

/// The one way to add: type it, then tap anything else worth saying.
void showAddSheet(
  BuildContext context,
  Deps deps, {
  String? initial,
  DateTime? day,
  String? listId,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  // Going through maybePop lets the sheet ask before discarding text.
  enableDrag: false,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: AddSheet(deps: deps, initial: initial, day: day, listId: listId),
  ),
);

class AddSheet extends StatefulWidget {
  const AddSheet({
    super.key,
    required this.deps,
    this.initial,
    this.day,
    this.listId,
  });

  final Deps deps;
  final String? initial;

  /// Set when the screen underneath is about one day or one list.
  final DateTime? day;
  final String? listId;

  @override
  State<AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<AddSheet> {
  late final _title = TextEditingController(text: widget.initial);
  late DateTime? _day = widget.day;
  late String? _list = widget.listId;
  int? _remind;
  int _priority = 0;
  bool _missing = false;

  /// Notifications were refused, so the reminder chosen will not ring.
  bool _silent = false;

  Deps get deps => widget.deps;
  DateTime get today => deps.planner.today;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  /// The day a reminder needs, today when none was chosen.
  DateTime get _remindDay => _day ?? today;

  String get _where {
    final day = _day;
    if (day != null) return shortDay(day, today);
    if (_remind != null) return 'Today';
    return deps.planner.list(_list)?.name ?? 'Inbox';
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _missing = true);
      return;
    }
    final where = _where;
    final day = _remind == null ? _day : _remindDay;
    deps.planner.add(
      title,
      date: day,
      remindAt: _remind,
      listId: _list,
      priority: _priority,
    );
    Navigator.pop(context);
    undoBar(context, deps, 'Added to $where');
  }

  @override
  Widget build(BuildContext context) {
    UnderlineInputBorder underline(double width) => UnderlineInputBorder(
      borderSide: BorderSide(
        color: Theme.of(context).colorScheme.onSurface,
        width: width,
      ),
    );
    final text = Theme.of(context).textTheme;
    final day = _day;
    final list = deps.planner.list(_list);
    final twin = _twin();
    return Guard(
      dirty: () => _title.text.trim().isNotEmpty,
      // The button sits outside the scroll, so the keyboard never hides it.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('New task', style: text.titleLarge)),
                      RoundButton(
                        Icons.close,
                        'Close',
                        onTap: () => Navigator.maybePop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('I need to', style: text.bodySmall),
                        TextField(
                          key: const Key('title'),
                          controller: _title,
                          autofocus: true,
                          textCapitalization: TextCapitalization.sentences,
                          style: text.titleLarge,
                          onChanged: (_) => setState(() => _missing = false),
                          onSubmitted: (_) => _save(),
                          decoration: InputDecoration(
                            filled: false,
                            hintText: 'call the dentist',
                            hintStyle: text.titleLarge!.copyWith(
                              color: Theme.of(context).colorScheme.outline,
                            ),
                            errorText: _missing
                                ? 'Type what you need to do'
                                : null,
                            enabledBorder: underline(1),
                            focusedBorder: underline(2),
                            border: underline(1),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 8,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Pill(
                              day == null ? 'When' : shortDay(day, today),
                              key: const Key('pill-when'),
                              icon: Icons.calendar_today_outlined,
                              on: day != null,
                              onTap: () async {
                                final picked = await pickWhen(
                                  context,
                                  today,
                                  current: day,
                                  someday: false,
                                  title: 'When',
                                );
                                if (picked != null) {
                                  setState(() => _day = picked.value);
                                }
                              },
                            ),
                            Pill(
                              _remind == null
                                  ? 'Remind me'
                                  : clockText(_remind!),
                              key: const Key('pill-remind'),
                              icon: Icons.notifications_none,
                              on: _remind != null,
                              onTap: () async {
                                final picked = await pickReminder(
                                  context,
                                  deps,
                                  _remindDay,
                                  current: _remind,
                                );
                                if (picked != null) {
                                  setState(() => _remind = picked.value);
                                  if (picked.value == null) return;
                                  final ok = await deps.device
                                      .requestNotifications();
                                  if (mounted) setState(() => _silent = !ok);
                                }
                              },
                            ),
                            Pill(
                              list?.name ?? 'List',
                              key: const Key('pill-list'),
                              icon: Icons.folder_outlined,
                              on: list != null,
                              onTap: () async {
                                final picked = await pickList(
                                  context,
                                  deps,
                                  current: _list,
                                );
                                if (picked != null) {
                                  setState(() => _list = picked.value);
                                }
                              },
                            ),
                            Pill(
                              _priority == 0
                                  ? 'Priority'
                                  : priorityNames[_priority]!,
                              key: const Key('pill-priority'),
                              icon: Icons.flag_outlined,
                              on: _priority > 0,
                              onTap: () async {
                                final picked = await pickPriority(
                                  context,
                                  current: _priority,
                                );
                                if (picked != null) {
                                  setState(() => _priority = picked.value);
                                }
                              },
                            ),
                          ],
                        ),
                        if (_silent && _remind != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(silentReminders, style: text.bodySmall),
                          ),
                        if (twin != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Already on your list: $twin',
                              style: text.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('save'),
                onPressed: _save,
                icon: const Icon(Icons.add),
                label: Text(
                  'Add to ${_where == 'Today' || _where == 'Tomorrow' ? _where.toLowerCase() : _where}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _twin() {
    final title = _title.text.trim().toLowerCase();
    if (title.isEmpty) return null;
    return deps.planner
        .tasks()
        .where((t) => !t.done && t.title.toLowerCase() == title)
        .firstOrNull
        ?.title;
  }
}
