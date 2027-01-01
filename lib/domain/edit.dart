/// Short confirmations: a sound in res/raw and a touch pattern.
enum Cue {
  tap(null, 'tick'),
  add('add', 'light'),
  complete('complete', 'confirm'),
  allDone('all_done', 'confirm'),
  delete('delete', 'heavy'),
  undo('undo', 'light'),
  drop('drop', 'light'),
  snooze('snooze', 'light'),
  error('error', 'reject');

  const Cue(this.sound, this.touch);

  final String? sound;
  final String touch;
}

/// What an undoable step did, and the sound it makes.
enum Edit {
  addTask(Cue.add),
  addList(Cue.add),
  complete(Cue.complete),
  reopen(),
  move(Cue.drop),
  park(Cue.snooze),
  delete(Cue.delete),
  recover(Cue.add),
  deleteList(Cue.delete),
  removeFile(Cue.delete),
  emptyTrash(Cue.delete),
  import(Cue.add),
  undone(Cue.undo),
  change();

  const Edit([this.cue]);

  final Cue? cue;
}
