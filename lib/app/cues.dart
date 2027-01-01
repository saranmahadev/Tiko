import 'package:material_ui/material_ui.dart';

import '../domain/edit.dart';
import '../domain/reminders.dart';
import 'deps.dart';

/// Plays cues, as far as settings and quiet hours allow.
class Cues {
  Cues(this.deps);

  final Deps deps;

  /// A selection tick from widgets that are not given [Deps].
  static void tick(BuildContext context) =>
      context.findAncestorWidgetOfExactType<CueScope>()?.cues.play(Cue.tap);

  void play(Cue cue) {
    final store = deps.store;
    final sound = store.setting('sound') == 'off' || _quiet ? null : cue.sound;
    final touch = store.setting('haptics') == 'off' ? null : cue.touch;
    if (sound != null || touch != null) deps.device.feedback(sound, touch);
  }

  bool get _quiet {
    final hours = quietHours(deps.store.setting('quiet'));
    if (hours == null) return false;
    final now = deps.store.clock();
    return isQuiet(hours, now.hour * 60 + now.minute);
  }

  /// Called after each undoable step.
  void step(Edit edit) {
    var cue = edit.cue;
    if (cue == null) return;
    if (edit == Edit.complete) {
      final planner = deps.planner;
      if (planner.dueToday().isEmpty &&
          planner.doneOn(planner.today).isNotEmpty) {
        cue = Cue.allDone;
      }
    }
    play(cue);
  }
}

class CueScope extends InheritedWidget {
  const CueScope({super.key, required this.cues, required super.child});

  final Cues cues;

  @override
  bool updateShouldNotify(CueScope old) => false;
}
