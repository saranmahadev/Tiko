import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/data/transfer.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

  test('DTA-3 exports in four formats', () {
    final p = h.planner;
    final home = p.addList('Home');
    p.add(
      'Paint, "blue"',
      listId: home.id,
      date: DateTime(2026, 12, 31),
      notes: 'two\nlines',
    );
    final json = jsonDecode(exportAs(p, Format.json)) as Map;
    final saved = (json['task'] as List<Object?>).single as Map;
    expect(saved['title'], 'Paint, "blue"');
    expect(exportAs(p, Format.csv), contains('"Paint, ""blue"""'));
    expect(exportAs(p, Format.markdown), contains('## Home'));
    final ics = exportAs(p, Format.ics);
    expect(ics, contains('BEGIN:VTODO'));
    expect(ics, contains('DUE;VALUE=DATE:20261231'));
  });

  test('DTA-4 our own exports read back', () {
    final p = h.planner;
    final home = p.addList('Home');
    final sum = p.add(
      '=sum',
      listId: home.id,
      date: DateTime(2027, 1, 5),
      notes: '- milk',
      priority: 2,
    );
    p.add('A step', parentId: sum.id);
    p.add('Parked', someday: true);
    p.add('Old', done: true);
    for (final format in [Format.json, Format.csv]) {
      final back = parseImport(exportAs(p, format));
      final first = back.firstWhere((d) => d.title == '=sum');
      expect(
        (first.date, first.list, first.priority, first.notes),
        (DateTime(2027, 1, 5), 'Home', 2, '- milk'),
        reason: format.name,
      );
      expect(back.firstWhere((d) => d.title == 'Parked').someday, isTrue);
      expect(back.firstWhere((d) => d.title == 'Old').done, isTrue);
    }
    final md = parseImport(exportAs(p, Format.markdown));
    expect(md.map((d) => (d.title, d.child)), [
      ('=sum', false),
      ('A step', true),
      ('Parked', false),
      ('Old', false),
    ]);
    expect(md.first.list, 'Home');
    expect(md.first.date, DateTime(2027, 1, 5));
    expect(md.last.done, isTrue);
  });

  test('DTA-4 imports the common formats as one step', () {
    final todoist = parseImport(
      'TYPE,CONTENT,DESCRIPTION,PRIORITY,INDENT,DATE\n'
      'task,Trip,,1,1,2027-01-05\n'
      'task,Tickets,,4,2,\n',
    );
    expect(todoist.map((d) => (d.title, d.priority, d.child)), [
      ('Trip', 1, false),
      ('Tickets', 0, true),
    ]);
    expect(todoist.first.date, DateTime(2027, 1, 5));

    final tick = parseImport(
      '"Date: 2026-12-28"\n'
      '"Version: 7.1"\n'
      '"List Name","Title","Content","Due Date","Priority","Status","Tags"\n'
      '"Work","Ship","notes","2027-01-02T00:00:00+0000","5","2","a, b"\n',
    ).single;
    expect(
      (tick.list, tick.title, tick.notes, tick.priority, tick.done),
      ('Work', 'Ship', 'notes', 1, true),
    );

    final msTodo = parseImport(
      'Subject,Due Date,Notes,Priority,Status\n'
      'Renew,1/9/2027,keep,Low,Not Started\n',
    ).single;
    expect((msTodo.date, msTodo.priority), (DateTime(2027, 1, 9), 3));

    expect(parseImport('- Milk\n* Eggs\n').map((d) => d.title), [
      'Milk',
      'Eggs',
    ]);

    final ics = parseImport(
      'BEGIN:VCALENDAR\r\nBEGIN:VTODO\r\nSUMMARY:Pay\\, now\r\n'
      'DUE:20270103T120000Z\r\nEND:VTODO\r\nEND:VCALENDAR\r\n',
    ).single;
    expect((ics.title, ics.date), ('Pay, now', DateTime(2027, 1, 3)));

    applyImport(h.planner, [...todoist, tick]);
    expect(h.planner.tasks(), hasLength(3));
    expect(h.planner.lists().single.name, 'Work');
    h.store.undo();
    expect(h.planner.tasks(), isEmpty);
    expect(h.planner.lists(), isEmpty);
  });

  test('DTA-4 files that are not task lists are refused', () {
    expect(parseImport('{"a": 1}'), isEmpty);
    expect(parseImport('PK\u0003\u0004\u0000\u0000stuff'), isEmpty);
    expect(parseImport(''), isEmpty);
  });

  testWidgets('DTA-11 an unknown priority does not break a screen', (t) async {
    applyImport(
      h.planner,
      parseImport(
        '{"task":[{"id":"a","title":"Odd","priority":9,"date":"2026-12-28"}]}',
      ),
    );
    await h.start(t);
    await tapAndSettle(t, text('Odd'));
    expect(t.takeException(), isNull);
  });
}
