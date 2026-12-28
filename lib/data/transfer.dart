import 'dart:convert';

import '../domain/day.dart';
import '../domain/outline.dart';
import '../domain/task.dart';
import 'backup.dart';
import 'planner.dart';

enum Format {
  json('JSON', 'tiko.json'),
  csv('CSV', 'tiko.csv'),
  markdown('Markdown', 'tiko.md'),
  ics('Calendar (ICS)', 'tiko.ics');

  const Format(this.label, this.file);

  final String label;
  final String file;
}

/// A task read from a file, before it is added.
class Draft {
  const Draft({
    required this.title,
    this.notes = '',
    this.list = '',
    this.tags = const [],
    this.priority = 0,
    this.date,
    this.done = false,
    this.child = false,
    this.planned,
    this.someday = false,
  });

  final String title;
  final String notes;
  final String list;
  final List<String> tags;
  final int priority;

  /// The deadline, and the day it is planned for.
  final DateTime? date;
  final DateTime? planned;
  final bool someday;
  final bool done;

  /// A subtask of the draft above it.
  final bool child;
}

String _cell(String v) {
  // A leading =, +, - or @ would run as a formula in a spreadsheet.
  final safe = v.startsWith(RegExp(r'[=+\-@]')) ? "'$v" : v;
  return safe.contains(RegExp('[",\n\r]'))
      ? '"${safe.replaceAll('"', '""')}"'
      : safe;
}

String _icsText(String v) => v
    .replaceAll('\\', '\\\\')
    .replaceAll(';', '\\;')
    .replaceAll(',', '\\,')
    .replaceAll('\r', '')
    .replaceAll('\n', '\\n');

String exportAs(Planner p, Format format) {
  final tasks = p.tasks().toList();
  String date(DateTime? d) => d == null ? '' : dayKey(d);
  String list(Task t) => p.project(t.projectId)?.name ?? '';
  switch (format) {
    case Format.json:
      return const JsonEncoder.withIndent('  ').convert(everything(p.store));
    case Format.csv:
      return [
        'Title,Notes,List,Tags,Priority,Planned,Deadline,Status',
        for (final t in tasks)
          [
            t.title,
            t.notes,
            list(t),
            t.tags.join(' '),
            t.priority == 0 ? '' : '${t.priority}',
            date(t.planned),
            date(t.deadline),
            t.status,
          ].map(_cell).join(','),
      ].join('\r\n');
    case Format.markdown:
      final out = StringBuffer('# Tiko\n');
      void write(Task t, String indent) {
        out.writeln(
          '$indent- [${t.done ? 'x' : ' '}] ${t.title}'
          '${t.deadline == null ? '' : ' (due ${date(t.deadline)})'}',
        );
        for (final k in p.subtasks(t.id)) {
          write(k, '$indent  ');
        }
      }

      final groups = <String, List<Task>>{};
      for (final t in tasks.where((t) => t.parentId == null)) {
        (groups[list(t).isEmpty ? 'Inbox' : list(t)] ??= []).add(t);
      }
      for (final MapEntry(:key, :value) in groups.entries) {
        out.writeln('\n## $key\n');
        for (final t in value) {
          write(t, '');
        }
      }
      return out.toString();
    case Format.ics:
      String stamp(DateTime d) => dayKey(d).replaceAll('-', '');
      return [
        'BEGIN:VCALENDAR',
        'VERSION:2.0',
        'PRODID:-//Tiko//EN',
        for (final t in tasks) ...[
          'BEGIN:VTODO',
          'UID:${t.id}@tiko',
          'SUMMARY:${_icsText(t.title)}',
          if (t.notes.isNotEmpty) 'DESCRIPTION:${_icsText(t.notes)}',
          if (t.planned != null) 'DTSTART;VALUE=DATE:${stamp(t.planned!)}',
          if (t.deadline != null) 'DUE;VALUE=DATE:${stamp(t.deadline!)}',
          'STATUS:${t.done ? 'COMPLETED' : 'NEEDS-ACTION'}',
          'END:VTODO',
        ],
        'END:VCALENDAR',
        '',
      ].join('\r\n');
  }
}

List<List<String>> parseCsv(String text) {
  final rows = <List<String>>[];
  var row = <String>[];
  var cell = StringBuffer();
  var quoted = false;
  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c != '"') {
        cell.write(c);
      } else if (i + 1 < text.length && text[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"' && cell.isEmpty) {
      quoted = true;
    } else if (c == ',') {
      row.add(cell.toString());
      cell = StringBuffer();
    } else if (c == '\n') {
      row.add(cell.toString());
      cell = StringBuffer();
      rows.add(row);
      row = [];
    } else if (c != '\r') {
      cell.write(c);
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) rows.add([...row, cell.toString()]);
  return rows.where((r) => r.any((c) => c.trim().isNotEmpty)).toList();
}

/// ISO, compact, or month/day/year.
DateTime? _date(String s) {
  final v = s.trim();
  if (v.isEmpty) return null;
  final us = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})').firstMatch(v);
  if (us != null) {
    return DateTime(int.parse(us[3]!), int.parse(us[1]!), int.parse(us[2]!));
  }
  final iso = RegExp(r'^(\d{4})-?(\d{2})-?(\d{2})').firstMatch(v);
  if (iso == null) return null;
  return DateTime(int.parse(iso[1]!), int.parse(iso[2]!), int.parse(iso[3]!));
}

/// Reads a Todoist, TickTick, Microsoft To Do (Outlook) or Tiko CSV, an ICS
/// calendar, or a plain list.
List<Draft> parseImport(String content) {
  final text = content.replaceFirst('\uFEFF', '');
  // A binary file is not a list.
  if (text.contains('\u0000')) return const [];
  if (text.trimLeft().startsWith(RegExp(r'[{\[]'))) {
    try {
      return _json(jsonDecode(text));
    } on FormatException {
      // A list that starts with a bracket.
    }
  }
  if (text.trimLeft().startsWith('BEGIN:VCALENDAR')) return _ics(text);
  final rows = parseCsv(text);
  const titles = ['title', 'content', 'subject', 'task'];
  // TickTick puts a few lines of notes above the header.
  final at = rows
      .take(10)
      .toList()
      .indexWhere(
        (r) =>
            r.length > 1 &&
            r.any((c) => titles.contains(c.trim().toLowerCase())),
      );
  if (at < 0) return _lines(text);
  final head = [for (final c in rows[at]) c.trim().toLowerCase()];
  // TickTick also has a column called Content, which holds notes.
  final titleColumn = head.contains('title')
      ? 'title'
      : titles.firstWhere(head.contains);
  final todoist = head.contains('type') && head.contains('indent');
  final tickTick = head.contains('list name');
  // Tiko's own export keeps both dates.
  final ours = head.contains('planned') && head.contains('deadline');
  final out = <Draft>[];
  for (final row in rows.skip(at + 1)) {
    String get(List<String> names) {
      for (final n in names) {
        final i = head.indexOf(n);
        if (i >= 0 && i < row.length && row[i].trim().isNotEmpty) {
          return row[i].trim();
        }
      }
      return '';
    }

    var title = get([titleColumn]);
    if (ours && title.startsWith(RegExp(r"'[=+\-@]"))) {
      title = title.substring(1);
    }
    if (title.isEmpty || (todoist && get(['type']) != 'task')) continue;
    final raw = get(['priority']).toLowerCase();
    final n = int.tryParse(raw);
    final priority = switch (raw) {
      'high' => 1,
      'normal' => 0,
      'low' => 4,
      _ when n == null => 0,
      // TickTick counts up: 1 low, 3 medium, 5 high.
      _ when tickTick => switch (n) {
        5 => 1,
        3 => 2,
        1 => 4,
        _ => 0,
      },
      _ => n >= 1 && n <= 4 ? n : 0,
    };
    final status = get(['status']).toLowerCase();
    out.add(
      Draft(
        title: title,
        notes: get([
          'notes',
          'description',
          if (titleColumn != 'content') 'content',
        ]),
        list: get(['list', 'list name', 'folder name', 'project']),
        tags: [
          for (final t in get([
            'tags',
            'categories',
          ]).split(RegExp('[,;]|\\s{1,}')))
            if (t.trim().isNotEmpty) t.trim(),
        ],
        priority: priority,
        date: _date(
          get(
            ours
                ? ['deadline']
                : ['deadline', 'due date', 'date', 'planned', 'start date'],
          ),
        ),
        planned: ours ? _date(get(['planned'])) : null,
        done:
            status == 'completed' ||
            status == 'done' ||
            (tickTick && (status == '1' || status == '2')),
        child:
            todoist &&
            (int.tryParse(get(['indent'])) ?? 1) > 1 &&
            out.isNotEmpty,
      ),
    );
  }
  return out;
}

List<Draft> _ics(String text) {
  // Long lines continue on the next one, after a space.
  final lines = text
      .replaceAll('\r\n', '\n')
      .replaceAll(RegExp('\n[ \t]'), '')
      .split('\n');
  final out = <Draft>[];
  Map<String, String>? item;
  String plain(String v) => v
      .replaceAll('\\n', '\n')
      .replaceAll('\\,', ',')
      .replaceAll('\\;', ';')
      .replaceAll('\\\\', '\\');
  var todo = false;
  for (final line in lines) {
    if (line == 'BEGIN:VTODO' || line == 'BEGIN:VEVENT') {
      item = {};
      todo = line == 'BEGIN:VTODO';
    } else if (line.startsWith('END:V') && item != null) {
      final title = plain(item['SUMMARY'] ?? '').trim();
      if (title.isNotEmpty) {
        out.add(
          Draft(
            title: title,
            notes: plain(item['DESCRIPTION'] ?? ''),
            date: _date(item['DUE'] ?? (todo ? '' : item['DTSTART'] ?? '')),
            planned: todo || item['DUE'] != null
                ? _date(item['DTSTART'] ?? '')
                : null,
            done: item['STATUS'] == 'COMPLETED',
          ),
        );
      }
      item = null;
    } else if (item != null && line.contains(':')) {
      final i = line.indexOf(':');
      item[line.substring(0, i).split(';').first] = line.substring(i + 1);
    }
  }
  return out;
}

/// Tiko's own JSON export. Other JSON is not a task list.
List<Draft> _json(Object? data) {
  if (data case {'task': final List<dynamic> tasks}) {
    final projects = {
      for (final p in data['project'] as List? ?? const [])
        if (p case {'id': final String id, 'name': final String name}) id: name,
    };
    final live = [
      for (final t in tasks)
        if (t is Map &&
            t['title'] is String &&
            t['deletedAt'] == null &&
            t['status'] != 'dropped')
          t,
    ];
    Draft draft(Map<dynamic, dynamic> t, bool child) => Draft(
      title: t['title'] as String,
      notes: t['notes'] is String ? t['notes'] as String : '',
      list: projects[t['projectId']] ?? '',
      tags: [...?(t['tags'] as List?)?.whereType<String>()],
      priority: t['priority'] is int ? t['priority'] as int : 0,
      date: _date(t['deadline'] is String ? t['deadline'] as String : ''),
      planned: _date(t['planned'] is String ? t['planned'] as String : ''),
      done: t['status'] == 'done',
      someday: t['someday'] == true,
      child: child,
    );
    return [
      for (final t in live.where((t) => t['parentId'] == null)) ...[
        draft(t, false),
        for (final k in live.where((k) => k['parentId'] == t['id']))
          draft(k, true),
      ],
    ];
  }
  return const [];
}

/// A plain list or a Markdown checklist, with `##` headings as lists.
List<Draft> _lines(String text) {
  final out = <Draft>[];
  var list = '';
  final box = RegExp(r'^\[( |x|X)\]\s*');
  final due = RegExp(r'\s*\(due (\d{4}-\d{2}-\d{2})\)$');
  for (final line in text.split('\n')) {
    final heading = RegExp(r'^(#+)\s+(.*)').firstMatch(line.trim());
    if (heading != null) {
      if (heading[1]!.length > 1) {
        list = heading[2] == 'Inbox' ? '' : heading[2]!;
      }
      continue;
    }
    for (final item in parseOutline(line.trim())) {
      final mark = box.firstMatch(item.title);
      var title = item.title.replaceFirst(box, '');
      final when = due.firstMatch(title);
      title = title.replaceFirst(due, '');
      if (title.isEmpty) continue;
      out.add(
        Draft(
          title: title,
          list: list,
          done: mark != null && mark[1] != ' ',
          date: when == null ? null : _date(when[1]!),
          child: out.isNotEmpty && line.startsWith(RegExp(r'\s')),
        ),
      );
    }
  }
  return out;
}

/// Adds the drafts as one step that can be undone.
void applyImport(Planner p, List<Draft> drafts) => p.store.change('Import', () {
  final lists = {for (final x in p.projects()) x.name: x.id};
  String? parent;
  for (final d in drafts) {
    final list = d.list.isEmpty || d.list.toLowerCase() == 'inbox'
        ? null
        : lists[d.list] ??= p.addProject(d.list).id;
    final t = p.add(d.title, {
      'notes': d.notes.isEmpty ? null : d.notes,
      'projectId': list,
      'parentId': d.child ? parent : null,
      'tags': d.tags.isEmpty ? null : d.tags,
      'priority': d.priority == 0 ? null : d.priority,
      'deadline': d.date == null ? null : dayKey(d.date!),
      'planned': d.planned == null ? null : dayKey(d.planned!),
      if (d.someday) 'someday': true,
      if (d.done) 'status': 'done',
      if (d.done) 'completedAt': p.now.millisecondsSinceEpoch,
    });
    if (!d.child) parent = t.id;
  }
});
