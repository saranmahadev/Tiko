import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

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
    for (final (kind, id, data) in db.all()) {
      (_docs[kind] ??= {})[id] = jsonDecode(data) as Doc;
    }
  }

  final SqliteDb db;
  final DateTime Function() clock;
  final String Function() newId;
  final _docs = <String, Map<String, Doc>>{};
  final _undo = <(String, List<(String, String, Doc?)>)>[];
  List<(String, String, Doc?)>? _open;

  /// Told the label of each step, for sounds and haptics.
  void Function(String label)? onStep;

  static final _random = Random.secure();
  static String _randomId() =>
      List.generate(12, (_) => _random.nextInt(36).toRadixString(36)).join();

  Iterable<Doc> all(String kind) => _docs[kind]?.values ?? const [];
  Doc? get(String kind, String id) => _docs[kind]?[id];
  Iterable<String> get kinds => _docs.keys;

  /// What the last undoable step did, or null if there is nothing to undo.
  String? get undoLabel => _undo.isEmpty ? null : _undo.last.$1;

  /// Identifies the last step, so a message undoes only its own.
  Object? get undoToken => _unchanged || _undo.isEmpty ? null : _undo.last.$2;

  /// Whether the last step turned out to change nothing.
  bool _unchanged = false;

  /// Redraws when something outside the data changed, such as the date.
  void touch() => notifyListeners();

  /// Groups every write in [body] into one undo step and one notification.
  T change<T>(String label, T Function() body) {
    if (_open != null) return body();
    final before = _open = [];
    late T result;
    try {
      db.batch(() => result = body());
    } catch (_) {
      _restore(before);
      rethrow;
    } finally {
      _open = null;
    }
    _unchanged = before.isEmpty;
    if (before.isNotEmpty) {
      _undo.add((label, before));
      if (_undo.length > 50) _undo.removeAt(0);
      notifyListeners();
      onStep?.call(label);
    }
    return result;
  }

  void put(String kind, Doc doc) => change('Change', () {
    final id = doc['id'] as String;
    _open!.add((kind, id, get(kind, id)));
    (_docs[kind] ??= {})[id] = doc;
    db.put(kind, id, jsonEncode(doc));
  });

  void remove(String kind, String id) => change('Delete', () {
    final old = get(kind, id);
    if (old == null) return;
    _open!.add((kind, id, old));
    _docs[kind]!.remove(id);
    db.remove(kind, id);
  });

  void _restore(List<(String, String, Doc?)> before) {
    for (final (kind, id, doc) in before.reversed) {
      if (doc == null) {
        _docs[kind]?.remove(id);
        db.remove(kind, id);
      } else {
        (_docs[kind] ??= {})[id] = doc;
        db.put(kind, id, jsonEncode(doc));
      }
    }
  }

  /// Takes back the last step; returns its label.
  String? undo() {
    if (_undo.isEmpty) return null;
    final (label, before) = _undo.removeLast();
    _unchanged = false;
    db.batch(() => _restore(before));
    notifyListeners();
    onStep?.call('Undo');
    return label;
  }

  String? setting(String key) => get('setting', key)?['value'] as String?;

  /// Settings are not part of undo.
  void setSetting(String key, String value) {
    final doc = <String, dynamic>{'id': key, 'value': value};
    (_docs['setting'] ??= {})[key] = doc;
    db.put('setting', key, jsonEncode(doc));
    notifyListeners();
  }

  /// Replaces everything, for restore and delete-everything.
  void replaceAll(
    Map<String, List<Doc>> next, {
    Map<String, Uint8List> blobs = const {},
  }) {
    db.batch(() {
      db.clear();
      blobs.forEach(db.putBlob);
      _docs.clear();
      for (final MapEntry(key: kind, value: docs) in next.entries) {
        for (final doc in docs) {
          final id = doc['id'] as String;
          (_docs[kind] ??= {})[id] = doc;
          db.put(kind, id, jsonEncode(doc));
        }
      }
    });
    _undo.clear();
    notifyListeners();
  }
}
