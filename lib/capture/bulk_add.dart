import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/outline.dart';
import '../ui/common.dart';

class BulkAdd extends StatefulWidget {
  const BulkAdd({super.key, required this.deps, this.initial = ''});

  final Deps deps;
  final String initial;

  @override
  State<BulkAdd> createState() => _BulkAddState();
}

class _BulkAddState extends State<BulkAdd> {
  late String _text = widget.initial;

  @override
  Widget build(BuildContext context) {
    final lines = parseOutline(_text);
    final kids = lines.where((l) => l.child).length;
    final tasks = lines.length - kids;
    return Guard(
      dirty: () => _text.trim().isNotEmpty,
      child: _screen(context, lines.length, tasks, kids),
    );
  }

  Widget _screen(BuildContext context, int all, int tasks, int kids) {
    return Screen(
      title: 'Brain dump',
      footer: FilledButton(
        onPressed: all == 0
            ? null
            : () {
                widget.deps.planner.addOutline(_text);
                Navigator.pop(context);
                undoBar(context, widget.deps, 'Added $all to Inbox');
              },
        child: Text('Add $all to Inbox'),
      ),
      children: [
        const Text('One thought per line. Indent a line to make it a subtask.'),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('dump'),
          initialValue: widget.initial,
          minLines: 10,
          maxLines: null,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Your list'),
          onChanged: (v) => setState(() => _text = v),
        ),
        const SizedBox(height: 8),
        Text(
          '$tasks task${tasks == 1 ? '' : 's'}, '
          '$kids subtask${kids == 1 ? '' : 's'}',
        ),
      ],
    );
  }
}
