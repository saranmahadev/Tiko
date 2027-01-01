import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/domain/edit.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

  test('STO-4 one action is one step, told once', () {
    final steps = <Edit>[];
    h.store.onStep = steps.add;
    var redraws = 0;
    h.store.addListener(() => redraws++);
    h.store.change(Edit.import, () {
      h.planner.add('A');
      h.planner.add('B');
    });
    expect(steps, [Edit.import]);
    expect(redraws, 1);
    expect(h.store.undo(), isTrue);
    expect(h.planner.tasks(), isEmpty);
    expect(h.store.undo(), isFalse);
  });

  test('STO-4 a step that changed nothing offers no undo', () {
    h.planner.add('A');
    expect(h.store.undoToken, isNotNull);
    h.store.change(Edit.move, () {});
    expect(h.store.undoToken, isNull);
  });

  test('STO-5 a failed action leaves nothing behind', () {
    h.planner.add('Kept');
    expect(
      () => h.store.change(Edit.import, () {
        h.planner.add('Half');
        throw StateError('stop');
      }),
      throwsStateError,
    );
    expect(h.planner.tasks().map((t) => t.title), ['Kept']);
    expect(h.db.all(), hasLength(1));
  });

  test('STO-5 a restore that fails keeps what was there', () {
    h.planner.add('Kept');
    expect(
      () => h.store.replaceAll({
        'task': [
          {'title': 'no id'},
        ],
      }),
      throwsA(isA<TypeError>()),
    );
    expect(h.planner.tasks().map((t) => t.title), ['Kept']);
    expect(h.db.all(), hasLength(1));
  });
}
