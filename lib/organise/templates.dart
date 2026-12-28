import '../data/planner.dart';
import '../domain/day.dart';
import '../domain/task.dart';
import '../ui/notes.dart';

Map<String, dynamic> _item(Planner p, Task t) {
  int? offset(DateTime? d) => d == null ? null : daysBetween(p.day, d);
  return {
    'title': t.title,
    'notes': clearChecks(t.notes),
    'priority': t.priority,
    'estimate': t.estimate,
    'planned': offset(t.planned),
    'deadline': offset(t.deadline),
    'steps': [for (final k in p.subtasks(t.id)) _item(p, k)],
  };
}

/// A template from one task, its steps and its checklist.
void saveTaskTemplate(Planner p, String taskId) {
  final t = p.task(taskId)!;
  p.store.put('template', {
    'id': p.store.newId(),
    'name': t.title,
    'area': p.project(t.projectId)?.area ?? 'Personal',
    'sequential': false,
    'tasks': [_item(p, t)],
  });
}

/// Keeps a project's tasks with dates as days from today.
void saveTemplate(Planner p, String projectId) {
  final project = p.project(projectId)!;
  p.store.put('template', {
    'id': p.store.newId(),
    'name': project.name,
    'area': project.area,
    'sequential': project.sequential,
    'tasks': [for (final t in p.inProject(projectId)) _item(p, t)],
  });
}

/// Makes a new project from a template, dated from today.
Project applyTemplate(Planner p, String templateId) =>
    p.store.change('Use template', () {
      final t = p.store.get('template', templateId)!;
      final project = p.addProject(
        t['name'] as String,
        area: t['area'] as String,
        fields: {'sequential': t['sequential']},
      );
      void create(Map<String, dynamic> item, String? parent) {
        String? date(Object? n) => n is int ? dayKey(addDays(p.day, n)) : null;
        final task = p.add(item['title'] as String, {
          'projectId': project.id,
          'parentId': parent,
          'notes': item['notes'],
          'priority': item['priority'],
          'estimate': item['estimate'],
          'planned': date(item['planned']),
          'deadline': date(item['deadline']),
        });
        for (final step in item['steps'] as List) {
          create(Map<String, dynamic>.from(step as Map), task.id);
        }
      }

      for (final item in t['tasks'] as List) {
        create(Map<String, dynamic>.from(item as Map), null);
      }
      return project;
    });
