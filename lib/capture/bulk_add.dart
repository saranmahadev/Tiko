import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../domain/outline.dart';
import '../ui/common.dart';

class BulkAdd extends StatefulWidget {
  const BulkAdd({super.key, required this.deps});

  final Deps deps;

  @override
  State<BulkAdd> createState() => _BulkAddState();
}

class _BulkAddState extends State<BulkAdd> {
  String _text = '';

  @override
  Widget build(BuildContext context) {
    final lines = parseOutline(_text);
    final kids = lines.where((l) => l.child).length;
    return Screen(
      title: 'Brain dump',
      footer: FilledButton(
        onPressed: lines.isEmpty
            ? null
            : () {
                widget.deps.planner.addOutline(_text);
                Navigator.pop(context);
              },
        child: Text('Add ${lines.length} to Inbox'),
      ),
      children: [
        const Text('One thought per line. Indent a line to make it a subtask.'),
        const SizedBox(height: 12),
        TextField(
          key: const Key('dump'),
          minLines: 10,
          maxLines: null,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Your list'),
          onChanged: (v) => setState(() => _text = v),
        ),
        const SizedBox(height: 8),
        Text('${lines.length - kids} tasks, $kids subtasks'),
      ],
    );
  }
}
