import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:tiko/data/db.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/data/store.dart';

/// A database whose disk can fill up.
class _FullDisk extends SqliteDb {
  _FullDisk() : super(sqlite3.openInMemory());

  bool full = false;

  @override
  void put(String kind, String id, String data) =>
      full ? throw StateError('disk full') : super.put(kind, id, data);
}

void main() {
  test('STO-9 a failed write changes nothing', () {
    final db = _FullDisk();
    final store = Store(db);
    final planner = Planner(store);
    final task = planner.add('Keep me');
    planner.rename(task.id, 'Renamed');

    db.full = true;
    expect(() => planner.add('Lost'), throwsStateError);
    expect(() => planner.rename(task.id, 'Other'), throwsStateError);
    expect(() => store.setSetting('theme', 'dark'), throwsStateError);
    expect(store.undo, throwsStateError);
    expect(planner.tasks().single.title, 'Renamed');
    expect(store.setting('theme'), isNull);

    db.full = false;
    expect(Planner(Store(db)).tasks().single.title, 'Renamed');
    // The step that could not be taken back is still there to take back.
    expect(store.undo(), isTrue);
    expect(planner.tasks().single.title, 'Keep me');
  });
}
