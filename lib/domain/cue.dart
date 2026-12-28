/// Short confirmations: a sound in res/raw and a touch pattern.
enum Cue {
  tap(null, 'tick'),
  add('add', 'light'),
  complete('complete', 'confirm'),
  allDone('all_done', 'confirm'),
  delete('delete', 'heavy'),
  undo('undo', 'light'),
  pick(null, 'longPress'),
  drop('drop', 'light'),
  snooze('snooze', 'light'),
  start('start', 'light'),
  finish('finish', 'confirm'),
  error('error', 'reject');

  const Cue(this.sound, this.touch);

  final String? sound;
  final String touch;
}

/// The cue for an undoable step, by its label.
Cue? cueFor(String step) => switch (step) {
  'Add task' || 'Add tasks' || 'Add project' || 'Add habit' => Cue.add,
  'Complete task' || 'Complete habit' => Cue.complete,
  'Delete task' || 'Delete' => Cue.delete,
  'Snooze' ||
  'Park' ||
  'Fresh Start' ||
  'Spread over the week' ||
  'Low-energy day' ||
  'Shutdown' => Cue.snooze,
  'Plan' => Cue.drop,
  'Undo' => Cue.undo,
  _ => null,
};
