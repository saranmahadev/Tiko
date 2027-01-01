import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/domain/repeat.dart';
import 'package:tiko/domain/search.dart';

import '../support/harness.dart';

Uint8List bytes(String s) => utf8.encode(s);

void main() {
  late Harness h;
  setUp(() => h = Harness());

  test('TSK-2 finishing a task finishes its steps', () {
    final p = h.planner;
    final trip = p.add('Trip');
    final trains = p.add('Trains', parentId: trip.id);
    p.add('Stay', parentId: trip.id);
    p.complete(trains.id);
    expect(p.progress(trip.id), (1, 2));
    p.complete(trip.id);
    expect(p.progress(trip.id), (2, 2));
    p.reopen(trip.id);
    expect(p.task(trip.id)!.done, isFalse);
  });

  test('TSK-3 a repeating task moves on and leaves a finished copy', () {
    final p = h.planner;
    final t = p.add(
      'Rent',
      date: DateTime(2027, 1, 31),
      repeat: const Repeat(unit: RepeatUnit.month),
    );
    final step = p.add('Transfer', parentId: t.id);
    p.complete(step.id);
    p.complete(t.id);
    var now = p.task(t.id)!;
    expect((now.done, now.date), (false, DateTime(2027, 2, 28)));
    expect(p.task(step.id)!.done, isFalse);
    final copy = p.tasks().singleWhere((x) => x.done && x.id != step.id);
    expect(
      (copy.title, copy.date, copy.repeat),
      ('Rent', DateTime(2027, 1, 31), null),
    );
    // The day of the month is remembered through February.
    p.complete(t.id);
    now = p.task(t.id)!;
    expect(now.date, DateTime(2027, 3, 31));
  });

  test('TSK-3 an undated repeating task counts from today', () {
    final p = h.planner;
    final t = p.add('Water');
    p.setRepeat(t.id, const Repeat(unit: RepeatUnit.day));
    expect(p.task(t.id)!.date, h.today);
    p.complete(t.id);
    expect(p.task(t.id)!.date, DateTime(2026, 12, 29));
  });

  test('TSK-5 the trash keeps 30 days, then removes the files too', () {
    final p = h.planner;
    final t = p.add('Lease');
    final step = p.add('Sign', parentId: t.id);
    final file = p.attach(t.id, 'lease.txt', bytes('terms'));
    p.delete(t.id);
    expect(p.tasks(), isEmpty);
    expect(p.trash(), hasLength(2));
    p.recover(t.id);
    expect(p.tasks(), hasLength(2));
    // A step recovered without its task stands on its own.
    p.delete(t.id);
    p.recover(step.id);
    expect(p.task(step.id)!.parentId, isNull);
    h.now = DateTime(2027, 1, 26);
    p.emptyTrash();
    expect(p.trash(), hasLength(1));
    h.now = DateTime(2027, 1, 28);
    p.emptyTrash();
    p.dropOrphans();
    expect(p.task(t.id), isNull);
    expect(h.store.all('file'), isEmpty);
    expect(h.db.blob(file), isNull);
  });

  test('TSK-6 finished tasks are logged by day', () {
    final p = h.planner;
    p.complete(p.add('A').id);
    h.now = DateTime(2026, 12, 29, 9);
    p.complete(p.add('B').id);
    expect(p.log().map((e) => (e.$1.day, e.$2.single.title)), [
      (29, 'B'),
      (28, 'A'),
    ]);
  });

  test('TSK-8 attachments are kept with their task, up to 10 MB', () {
    final p = h.planner;
    final t = p.add('Lease');
    final id = p.attach(t.id, 'lease.txt', bytes('terms'));
    expect(p.attachments(t.id).single.name, 'lease.txt');
    expect(h.db.blob(id), bytes('terms'));
    expect(
      () => p.attach(t.id, 'big', Uint8List(11 * 1024 * 1024)),
      throwsArgumentError,
    );
    p.removeAttachment(id);
    expect(p.attachments(t.id), isEmpty);
    // The bytes wait, so the removal can be undone.
    h.store.undo();
    expect(h.db.blob(id), bytes('terms'));
  });

  test('LST-5 search looks in titles and notes, narrowed by filters', () {
    final p = h.planner;
    p.add('Buy milk', priority: 1);
    p.add('Errand', notes: 'milk and bread', date: h.today);
    p.add('Old milk', done: true);
    p.add('Other');
    List<String> found(String words, [Set<SearchFilter> f = const {}]) => [
      for (final t in p.search(words, f)) t.title,
    ];
    expect(found('MILK'), ['Buy milk', 'Errand', 'Old milk']);
    expect(found('milk bread'), ['Errand']);
    expect(found('milk', {SearchFilter.open}), ['Buy milk', 'Errand']);
    expect(found('', {SearchFilter.done}), ['Old milk']);
    expect(found('', {SearchFilter.high}), ['Buy milk']);
    expect(found('', {SearchFilter.dated}), ['Errand']);
  });

  test('LST-2 deleting a list keeps its tasks', () {
    final p = h.planner;
    final list = p.addList('Garden');
    p.add('Seeds', listId: list.id);
    p.renameList(list.id, '  ');
    p.renameList(list.id, 'Yard');
    expect(p.list(list.id)!.name, 'Yard');
    p.deleteList(list.id);
    expect(p.lists(), isEmpty);
    expect(p.inbox().single.title, 'Seeds');
    h.store.undo();
    expect(p.inList(list.id), hasLength(1));
  });

  test('DTA-9 attachments stop at 50 MB in total', () {
    final task = h.planner.add('Big');
    final nine = Uint8List(9 * 1024 * 1024);
    for (var i = 0; i < 5; i++) {
      h.planner.attach(task.id, 'f$i', nine);
    }
    expect(h.planner.roomFor(nine.length), isFalse);
    expect(() => h.planner.attach(task.id, 'f5', nine), throwsArgumentError);
  });
}
