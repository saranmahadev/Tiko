import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../domain/edit.dart';
import 'db.dart';

typedef Doc = Map<String, dynamic>;

/// Every record, held in memory and written through to the database.
///
/// Records are replaced, never mutated, so an undo step only needs the old
/// references.
class Store extends ChangeNotifier {
  Store(this.db, {DateTime Function()? clock, String Function()? newId})
    : clock = clock ?? DateTime.now,
      newId = newId ?? _randomId {
    _load();
  }

  void _load() {
    for (final (kind, id, data) in db.all()) {
      (_docs[kind] ??= {})[id] = jsonDecode(data) as Doc;
    }
  }

  /// Reads everything again, after another copy of the app wrote to it.
  void reload() {
    _docs.clear();
    _derived.clear();
    _undo.clear();
    _load();
    notifyListeners();
  }

  final SqliteDb db;
  final DateTime Function() clock;
  final String Function() newId;
  final _docs = <String, Map<String, Doc>>{};
  final _undo = <List<(String, String, Doc?)>>[];
  List<(String, String, Doc?)>? _open;

  /// Told what each step did, for sounds and haptics.
  void Function(Edit edit)? onStep;

  static final _random = Random.secure();
  static String _randomId() =>
      List.generate(12, (_) => _random.nextInt(36).toRadixString(36)).join();

  Iterable<Doc> all(String kind) => _docs[kind]?.values ?? const [];
  Doc? get(String kind, String id) => _docs[kind]?[id];
  Iterable<String> get kinds => _docs.keys;

  final _derived = <String, Object>{};

  /// Something worked out from all records of [kind], kept until one changes.
  /// Each kind has one such value.
  T derived<T extends Object>(String kind, T Function(Iterable<Doc>) build) =>
      (_derived[kind] ??= build(all(kind))) as T;

  /// Identifies the last step, so a message undoes only its own.
  Object? get undoToken => _unchanged || _undo.isEmpty ? null : _undo.last;

  /// Whether the last step turned out to change nothing.
  bool _unchanged = false;

  /// Redraws when something outside the data changed, such as the date.
  void touch() => notifyListeners();

  /// Groups every write in [body] into one undo step and one notification.
  T change<T>(Edit edit, T Function() body) {
    if (_open != null) return body();
    final before = _open = [];
    late T result;
    try {
      db.batch(() => result = body());
    } catch (_) {
      // The database has rolled itself back.
      _remember(before);
      rethrow;
    } finally {
      _open = null;
    }
    _unchanged = before.isEmpty;
    if (before.isNotEmpty) {
      _undo.add(before);
      if (_undo.length > 50) _undo.removeAt(0);
      notifyListeners();
      onStep?.call(edit);
    }
    return result;
  }

  void put(String kind, Doc doc) => change(Edit.change, () {
    final id = doc['id'] as String;
    final old = get(kind, id);
    db.put(kind, id, jsonEncode(doc));
    _open!.add((kind, id, old));
    (_docs[kind] ??= {})[id] = doc;
    _derived.remove(kind);
  });

  void remove(String kind, String id) => change(Edit.change, () {
    final old = get(kind, id);
    if (old == null) return;
    db.remove(kind, id);
    _open!.add((kind, id, old));
    _docs[kind]!.remove(id);
    _derived.remove(kind);
  });

  /// Puts back in memory what was there before the writes in [before].
  void _remember(List<(String, String, Doc?)> before) {
    for (final (kind, id, doc) in before.reversed) {
      _derived.remove(kind);
      if (doc == null) {
        _docs[kind]?.remove(id);
      } else {
        (_docs[kind] ??= {})[id] = doc;
      }
    }
  }

  /// Takes back the last step; false if there is none.
  bool undo() {
    if (_undo.isEmpty) return false;
    final before = _undo.last;
    db.batch(() {
      for (final (kind, id, doc) in before.reversed) {
        if (doc == null) {
          db.remove(kind, id);
        } else {
          db.put(kind, id, jsonEncode(doc));
        }
      }
    });
    _undo.removeLast();
    _remember(before);
    _unchanged = false;
    notifyListeners();
    onStep?.call(Edit.undone);
    return true;
  }

  String? setting(String key) => get('setting', key)?['value'] as String?;

  /// Settings are not part of undo.
  void setSetting(String key, String value) {
    final doc = <String, dynamic>{'id': key, 'value': value};
    db.put('setting', key, jsonEncode(doc));
    (_docs['setting'] ??= {})[key] = doc;
    notifyListeners();
  }

  /// Replaces everything, for restore and delete-everything.
  void replaceAll(
    Map<String, List<Doc>> next, {
    Map<String, Uint8List> blobs = const {},
  }) {
    final docs = <String, Map<String, Doc>>{};
    db.batch(() {
      db.clear();
      blobs.forEach(db.putBlob);
      for (final MapEntry(key: kind, value: list) in next.entries) {
        for (final doc in list) {
          final id = doc['id'] as String;
          (docs[kind] ??= {})[id] = doc;
          db.put(kind, id, jsonEncode(doc));
        }
      }
    });
    _docs
      ..clear()
      ..addAll(docs);
    _derived.clear();
    _undo.clear();
    notifyListeners();
  }
}
