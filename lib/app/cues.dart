import 'package:material_ui/material_ui.dart';

import '../domain/cue.dart';
import 'deps.dart';
import 'sync.dart';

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
    final minute = now.hour * 60 + now.minute;
    return hours.from <= hours.to
        ? minute >= hours.from && minute < hours.to
        : minute >= hours.from || minute < hours.to;
  }

  /// Called after each undoable step.
  void step(String label) {
    var cue = cueFor(label);
    if (cue == null) return;
    if (label == 'Complete task') {
      final planner = deps.planner;
      final left = [
        ...planner.today(evening: false),
        ...planner.today(evening: true),
      ];
      if (left.every((t) => t.event) &&
          planner.doneOn(planner.day).isNotEmpty) {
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
