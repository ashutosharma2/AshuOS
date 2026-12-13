import '../../../shared/models/life_area.dart';
import '../../../shared/utils/dates.dart';

/// Something to do. It belongs to one goal at most, and to one of that goal's
/// milestones at most (ADR-004).
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.createdAt,
    this.area,
    this.goalId,
    this.milestoneId,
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
  Task finished(DateTime? at) => Task(
    id: id,
    title: title,
    area: area,
    goalId: goalId,
    milestoneId: milestoneId,
    day: day,
    minutes: minutes,
    isPriority: isPriority,
    createdAt: createdAt,
    completedAt: at,
  );
}

abstract interface class TaskRepository {
  /// Every task, the oldest first.
  Future<List<Task>> all();

  /// Adds the task, or replaces the one with the same id.
  Future<void> save(Task task);

  /// Removes the task. If it was finished, the history keeps that.
  Future<void> delete(String id);
}
