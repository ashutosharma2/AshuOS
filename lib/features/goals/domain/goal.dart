import '../../../shared/models/life_area.dart';

/// A checkpoint on the way to a goal. It belongs to one goal, and is saved
/// inside it (ADR-004).
class Milestone {
  const Milestone({
    required this.id,
    required this.title,
    this.doneWhen = '',
    this.completedAt,
  });

  final String id;
  final String title;

  /// How to tell it is finished. Can be empty.
  final String doneWhen;
  final DateTime? completedAt;

  bool get isDone => completedAt != null;

  /// Finished at [at], or not finished when that is null.
  Milestone finished(DateTime? at) =>
      Milestone(id: id, title: title, doneWhen: doneWhen, completedAt: at);
}

class Goal {
  const Goal({
    required this.id,
    required this.title,
    required this.area,
    required this.createdAt,
    this.why = '',
    this.milestones = const [],
    this.targetDate,
    this.completedAt,
  });

  final String id;
  final String title;

  /// The vision this goal serves, in plain words. Can be empty.
  final String why;
  final LifeArea area;
  final List<Milestone> milestones;
  final DateTime createdAt;

  /// A day, without a time.
  final DateTime? targetDate;
  final DateTime? completedAt;

  bool get isDone => completedAt != null;

  int get doneCount => milestones.where((m) => m.isDone).length;

  /// Finished milestones as a share of all of them. A goal without milestones
  /// has made no measurable progress. Finishing tasks never moves this.
  double get progress => milestones.isEmpty ? 0 : doneCount / milestones.length;

  /// The first milestone still to do.
  Milestone? get next => milestones.where((m) => !m.isDone).firstOrNull;

  String get progressText => switch (milestones.length) {
    0 => 'No milestones yet',
    1 => '$doneCount of 1 milestone',
    final total => '$doneCount of $total milestones',
  };

  Milestone? milestone(String? id) =>
      milestones.where((m) => m.id == id).firstOrNull;

  /// Finished at [at], or open again when that is null.
  Goal finished(DateTime? at) => _copy(milestones, at);

  /// Adds [milestone], or replaces the one with the same id.
  Goal withMilestone(Milestone milestone) => _copy(
    this.milestone(milestone.id) == null
        ? [...milestones, milestone]
        : [for (final m in milestones) m.id == milestone.id ? milestone : m],
    completedAt,
  );

  Goal withoutMilestone(String id) => _copy([
    for (final m in milestones)
      if (m.id != id) m,
  ], completedAt);

  Goal _copy(List<Milestone> milestones, DateTime? completedAt) => Goal(
    id: id,
    title: title,
    why: why,
    area: area,
    milestones: milestones,
    createdAt: createdAt,
    targetDate: targetDate,
    completedAt: completedAt,
  );
}

abstract interface class GoalRepository {
  /// Every goal, the oldest first.
  Future<List<Goal>> all();

  /// Adds the goal, or replaces the one with the same id. Tasks lose their
  /// link to any of its milestones that no longer exist.
  Future<void> save(Goal goal);

  /// Removes the goal and its milestones. Its tasks, projects and systems stay,
  /// without a goal, and the history keeps what was finished.
  Future<void> delete(String id);
}
