import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _features = {
  'backup',
  'capture',
  'lists',
  'lock',
  'plan',
  'search',
  'settings',
  'shell',
  'tasks',
  'today',
};

/// What each folder of lib/ may import from, besides itself.
const _mayUse = {
  'domain': <String>{},
  'design': <String>{},
  'platform': {'domain'},
  'data': {'domain', 'platform'},
  'ui': {'domain', 'platform', 'design', 'app'},
};

void main() {
  test('REL-6 lower layers never import higher ones', () {
    final relative = RegExp(r"^import '(\.\./[^']+)';", multiLine: true);
    final broken = <String>[];
    final folders = <String>{};
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final parts = file.uri.pathSegments;
      if (parts.length < 3) continue;
      final folder = parts[1];
      folders.add(folder);
      final allowed = _mayUse[folder];
      // App and features put the pieces together, so they may use any.
      if (allowed == null) continue;
      for (final m in relative.allMatches(file.readAsStringSync())) {
        final used = file.uri.resolve(m[1]!).pathSegments[1];
        if (used != folder && !allowed.contains(used)) {
          broken.add('${file.path} imports ${m[1]}');
        }
      }
    }
    expect(broken, isEmpty);
    // A new folder has to be placed in a layer.
    expect(folders.difference({..._features, ..._mayUse.keys, 'app'}), isEmpty);
  });
}
