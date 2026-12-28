import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import 'timer_text.dart';

/// Only the task and its timer.
class FocusMode extends StatefulWidget {
  const FocusMode({
    super.key,
    required this.deps,
    required this.title,
    required this.start,
    required this.length,
  });

  final Deps deps;
  final String title;
  final DateTime start;

  /// Minutes, or 0 to count up.
  final int length;

  @override
  State<FocusMode> createState() => _FocusModeState();
}

class _FocusModeState extends State<FocusMode> {
  late final _tick = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() {}),
  );
  bool _sound = false;

  @override
  void initState() {
    super.initState();
    _tick;
  }

  @override
  void dispose() {
    _tick.cancel();
    if (_sound) widget.deps.device.ambient(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = widget.deps.store.clock().difference(widget.start);
    final shown = widget.length == 0
        ? elapsed
        : Duration(minutes: widget.length) - elapsed;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: text.titleLarge,
                ),
                const SizedBox(height: 24),
                Text(
                  '${shown.isNegative ? '+' : ''}${mmss(shown)}',
                  style: text.displaySmall?.copyWith(fontSize: 72),
                ),
                const SizedBox(height: 48),
                SwitchListTile(
                  key: const Key('ambient'),
                  title: const Text('Quiet background sound'),
                  value: _sound,
                  onChanged: (v) {
                    setState(() => _sound = v);
                    widget.deps.device.ambient(v);
                  },
                ),
                TextButton(
                  key: const Key('leave'),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Leave focus mode'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
