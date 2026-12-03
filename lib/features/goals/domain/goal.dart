import '../../../shared/models/life_area.dart';

class Milestone {
  const Milestone({
    required this.title,
    required this.doneWhen,
    this.isDone = false,
  });

  final String title;

  /// How to tell it is finished.
  final String doneWhen;
  final bool isDone;
}

class Goal {
  const Goal({
    required this.id,
    required this.title,
    required this.why,
    required this.area,
    required this.milestones,
    this.targetDate,
  });

  final String id;
  final String title;

  /// The vision this goal serves, in plain words.
  final String why;
  final LifeArea area;
  final List<Milestone> milestones;
  final DateTime? targetDate;

  int get doneCount => milestones.where((m) => m.isDone).length;

  /// Finished milestones as a share of all of them. A goal without milestones
  /// has made no measurable progress.
  double get progress => milestones.isEmpty ? 0 : doneCount / milestones.length;

  /// The first milestone still to do.
  Milestone? get next => milestones.where((m) => !m.isDone).firstOrNull;

  String get progressText => milestones.isEmpty
      ? 'No milestones yet'
      : '$doneCount of ${milestones.length} milestones';
}

abstract interface class GoalRepository {
  Future<List<Goal>> all();
}
