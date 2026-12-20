import '../../../shared/models/life_area.dart';
import '../../../shared/utils/dates.dart';

/// Something to do. It belongs to one goal at most, and to one of that goal's
/// milestones at most (ADR-004). It also belongs to one project or system at
/// most, and then it has the same goal as that (ADR-007).
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.createdAt,
    this.area,
    this.goalId,
    this.milestoneId,
    this.effortId,
    this.day,
    this.minutes,
    this.isPriority = false,
    this.completedAt,
  });

  final String id;
  final String title;
  final LifeArea? area;
  final String? goalId;
  final String? milestoneId;

  /// The project or system it is part of.
  final String? effortId;

  /// The day it is planned for, without a time.
  final DateTime? day;

  /// How long it should take.
  final int? minutes;
  final bool isPriority;
  final DateTime createdAt;
  final DateTime? completedAt;

  bool get isDone => completedAt != null;

  bool isDoneOn(DateTime day) =>
      completedAt != null && dateOnly(completedAt!) == dateOnly(day);

  /// Finished at [at], or open again when that is null.
  Task finished(DateTime? at) => _copy(day, at);

  /// Planned for [day].
  Task plannedFor(DateTime day) => _copy(dateOnly(day), completedAt);

  Task _copy(DateTime? day, DateTime? completedAt) => Task(
    id: id,
    title: title,
    area: area,
    goalId: goalId,
    milestoneId: milestoneId,
    effortId: effortId,
    day: day,
    minutes: minutes,
    isPriority: isPriority,
    createdAt: createdAt,
    completedAt: completedAt,
  );
}

abstract interface class TaskRepository {
  /// Every task, the oldest first.
  Future<List<Task>> all();

  /// Adds the task, or replaces the one with the same id.
  Future<void> save(Task task);

  /// Saves several tasks, all of them or none.
  Future<void> saveAll(List<Task> tasks);

  /// Removes the task. If it was finished, the history keeps that.
  Future<void> delete(String id);
}
