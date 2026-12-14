import '../../../shared/models/life_area.dart';
import '../../tasks/domain/task.dart';

/// The two ways of working towards something (ADR-007).
enum EffortKind {
  /// Has an end, such as building a website.
  project(
    label: 'Project',
    plural: 'Projects',
    ended: 'Finished',
    end: 'Mark project as finished',
    reopen: 'Open project again',
  ),

  /// Keeps going, such as gym training. It can be stopped, but that is not an
  /// achievement, so it never enters the history.
  system(
    label: 'System',
    plural: 'Systems',
    ended: 'Stopped',
    end: 'Stop this system',
    reopen: 'Start it again',
  );

  const EffortKind({
    required this.label,
    required this.plural,
    required this.ended,
    required this.end,
    required this.reopen,
  });

  final String label;
  final String plural;

  /// What it is once it has ended.
  final String ended;

  /// The button that ends it, and the one that undoes that.
  final String end;
  final String reopen;
}

/// A project or a system. It belongs to one goal at most.
class Effort {
  const Effort({
    required this.id,
    required this.kind,
    required this.title,
    required this.area,
    required this.createdAt,
    this.note = '',
    this.goalId,
    this.targetDate,
    this.endedAt,
  });

  final String id;
  final EffortKind kind;
  final String title;

  /// What done looks like for a project, or what a system is for. Can be
  /// empty.
  final String note;
  final LifeArea area;
  final String? goalId;
  final DateTime createdAt;

  /// A day, without a time. Only projects have one.
  final DateTime? targetDate;

  /// When the project was finished or the system was stopped.
  final DateTime? endedAt;

  bool get isOpen => endedAt == null;

  /// Ended at [at], or open again when that is null.
  Effort ended(DateTime? at) => Effort(
    id: id,
    kind: kind,
    title: title,
    note: note,
    area: area,
    goalId: goalId,
    targetDate: targetDate,
    createdAt: createdAt,
    endedAt: at,
  );
}

/// One project's or system's tasks, in a few words. A project counts towards
/// its end. A system has no end, so it only says what is waiting.
String tasksNote(EffortKind kind, List<Task> tasks) {
  if (tasks.isEmpty) return 'No tasks yet';
  final done = tasks.where((task) => task.isDone).length;
  final open = tasks.length - done;
  return switch (kind) {
    EffortKind.project when tasks.length == 1 => '$done of 1 task done',
    EffortKind.project => '$done of ${tasks.length} tasks done',
    EffortKind.system => switch (open) {
      0 => 'Nothing to do right now',
      1 => '1 task to do',
      _ => '$open tasks to do',
    },
  };
}

abstract interface class EffortRepository {
  /// Every project and system, the oldest first.
  Future<List<Effort>> all();

  /// Adds it, or replaces the one with the same id. Its tasks follow it to
  /// its goal.
  Future<void> save(Effort effort);

  /// Removes it. Its tasks stay and keep their goal, and the history keeps a
  /// finished project.
  Future<void> delete(String id);
}
