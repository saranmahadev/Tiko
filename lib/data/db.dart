import 'package:sqlite3/sqlite3.dart';

import 'key_store.dart';

/// One table of JSON documents.
class SqliteDb {
  SqliteDb(this._db) {
    _db.execute(
      'CREATE TABLE IF NOT EXISTS doc '
      '(kind TEXT, id TEXT, data TEXT, PRIMARY KEY (kind, id))',
    );
  }

  /// Opens the file at [path], encrypted with [key] (64 hex characters).
  ///
  /// Throws if no cipher is active, so a build without encryption fails
  /// loudly instead of storing plain text.
  factory SqliteDb.encrypted(String path, String key) {
    if (!KeyStore.isValid(key)) throw ArgumentError('not a database key');
    final db = sqlite3.open(path);
    db.execute("PRAGMA key = '$key'");
    if (db.select('PRAGMA cipher').isEmpty) {
      db.close();
      throw StateError('no active cipher: the sqlite3mc build is not in use');
    }
    return SqliteDb(db);
  }

  final Database _db;

  Iterable<(String, String, String)> all() => _db
      .select('SELECT kind, id, data FROM doc ORDER BY rowid')
      .map(
        (r) => (r['kind'] as String, r['id'] as String, r['data'] as String),
      );

  void put(String kind, String id, String data) => _db.execute(
    'INSERT INTO doc VALUES (?, ?, ?) '
    'ON CONFLICT (kind, id) DO UPDATE SET data = excluded.data',
    [kind, id, data],
  );

  void remove(String kind, String id) =>
      _db.execute('DELETE FROM doc WHERE kind = ? AND id = ?', [kind, id]);

  void clear() => _db.execute('DELETE FROM doc');

  /// Runs [body] in one transaction.
  void batch(void Function() body) {
    _db.execute('BEGIN');
    try {
      body();
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  void close() => _db.close();
}
