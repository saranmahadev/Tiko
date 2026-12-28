import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../ui/common.dart';

class NewField extends StatefulWidget {
  const NewField({super.key, required this.deps});

  final Deps deps;

  @override
  State<NewField> createState() => _NewFieldState();
}

class _NewFieldState extends State<NewField> {
  String _name = '';
  String _type = 'text';
  String _options = '';

  @override
  Widget build(BuildContext context) => Screen(
    title: 'New field',
    footer: FilledButton(
      onPressed: () {
        final options = [
          for (final o in _options.split(','))
            if (o.trim().isNotEmpty) o.trim(),
        ];
        if (_name.trim().isEmpty || (_type == 'choice' && options.isEmpty)) {
          return;
        }
        widget.deps.planner.addField(_name.trim(), _type, options);
        Navigator.pop(context);
      },
      child: const Text('Save field'),
    ),
    children: [
      TextField(
        decoration: const InputDecoration(labelText: 'Name'),
        onChanged: (v) => _name = v,
      ),
      const Section('Type'),
      Choices<String>(
        options: const {
          'text': 'Text',
          'number': 'Number',
          'date': 'Date',
          'choice': 'Choice',
        },
        value: _type,
        onSelected: (v) => setState(() => _type = v!),
      ),
      if (_type == 'choice')
        TextField(
          decoration: const InputDecoration(
            labelText: 'Choices, separated by commas',
          ),
          onChanged: (v) => _options = v,
        ),
    ],
  );
}
