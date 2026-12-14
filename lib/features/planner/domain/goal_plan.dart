import '../../../core/utils/check_text.dart';
import '../../../shared/utils/dates.dart';
import '../../efforts/domain/effort.dart';
import '../../goals/domain/goal.dart';
import '../../tasks/domain/task.dart';

/// A suggested checkpoint for a goal.
class PlannedMilestone {
  const PlannedMilestone({required this.title, required this.doneWhen});

  final String title;
  final String doneWhen;
}

/// A suggested routine that keeps a goal moving.
class PlannedSystem {
  const PlannedSystem({required this.title, required this.rhythm});

  final String title;

  /// How often and how long.
  final String rhythm;
}

/// A suggested first task.
class PlannedTask {
  const PlannedTask({
    required this.title,
    required this.minutes,
    required this.inDays,
  });

  final String title;
  final int minutes;

  /// Days from now. Zero is today.
  final int inDays;
}

/// A whole suggested plan. Nothing in it is saved until the person uses it.
class GoalPlan {
  const GoalPlan({
    required this.milestones,
    required this.system,
    required this.tasks,
  });

  final List<PlannedMilestone> milestones;
  final PlannedSystem? system;
  final List<PlannedTask> tasks;

  bool get isEmpty => milestones.isEmpty && system == null && tasks.isEmpty;
}

/// Reads a plan from an answer, or returns null when it makes no sense. What
/// an AI sends is never trusted: everything is checked before it is shown.
GoalPlan? readPlan(Object? answer) {
  if (answer is! Map) return null;
  final milestones = answer['milestones'];
  final system = answer['system'];
  final tasks = answer['tasks'];
  if (milestones is! List || system is! Map || tasks is! List) return null;
  if (milestones.isEmpty || milestones.length > 8) return null;
  if (tasks.isEmpty || tasks.length > 6) return null;

  final plannedMilestones = <PlannedMilestone>[];
  for (final item in milestones) {
    if (item is! Map) return null;
    final title = _title(item['title']);
    final doneWhen = _note(item['done_when']);
    if (title == null || doneWhen == null) return null;
    plannedMilestones.add(PlannedMilestone(title: title, doneWhen: doneWhen));
  }
  final plannedTasks = <PlannedTask>[];
  for (final item in tasks) {
    if (item is! Map) return null;
    final title = _title(item['title']);
    final minutes = item['minutes'];
    final inDays = item['days_from_now'];
    if (title == null || minutes is! int || inDays is! int) return null;
    if (minutes < 5 || minutes > 240 || inDays < 0 || inDays > 14) return null;
    plannedTasks.add(
      PlannedTask(title: title, minutes: minutes, inDays: inDays),
    );
  }
  final systemTitle = _title(system['title']);
  final rhythm = _note(system['rhythm']);
  if (systemTitle == null || rhythm == null) return null;
  return GoalPlan(
    milestones: plannedMilestones,
    system: PlannedSystem(title: systemTitle, rhythm: rhythm),
    tasks: plannedTasks,
  );
}

/// Too long is no reason to lose a whole plan that was paid for, so a long
/// text is shortened. An empty or missing one still is.
String? _title(Object? value) => _text(value, maxTitleLength);

String? _note(Object? value) => _text(value, maxNoteLength);

String? _text(Object? value, int limit) =>
    value is String && value.trim().isNotEmpty
    ? shorten(value.trim(), limit)
    : null;

/// Everything a used plan adds. [newId] gives each thing its own id.
({List<Milestone> milestones, Effort? system, List<Task> tasks}) whatToAdd(
  GoalPlan plan,
  Goal goal, {
  required DateTime now,
  required String Function() newId,
}) {
  final milestones = [
    for (final milestone in plan.milestones)
      Milestone(
        id: newId(),
        title: milestone.title,
        doneWhen: milestone.doneWhen,
      ),
  ];
  final system = switch (plan.system) {
    null => null,
    final planned => Effort(
      id: newId(),
      kind: EffortKind.system,
      title: planned.title,
      note: planned.rhythm,
      area: goal.area,
      goalId: goal.id,
      createdAt: now,
    ),
  };
  // The first steps serve whatever comes next, which may be a milestone the
  // goal already had.
  final next = goal.next ?? milestones.firstOrNull;
  return (
    milestones: milestones,
    system: system,
    tasks: [
      for (final (i, task) in plan.tasks.indexed)
        Task(
          id: newId(),
          title: task.title,
          minutes: task.minutes,
          day: addDays(dateOnly(now), task.inDays),
          area: goal.area,
          goalId: goal.id,
          milestoneId: next?.id,
          effortId: system?.id,
          // Keeps the suggested order.
          createdAt: now.add(Duration(milliseconds: i)),
        ),
    ],
  );
}

/// Why a plan could not be made.
enum PlannerProblem {
  noKey,
  badKey,
  noCredit,
  busy,
  offline,
  refused,
  unreadable,
  unexpected,
}

class PlannerException implements Exception {
  const PlannerException(this.problem, {this.status});

  final PlannerProblem problem;

  /// What the service answered with, such as 400.
  final int? status;

  /// A short name for what went wrong, to tell someone who can fix it.
  String get code => status == null ? problem.name : '${problem.name} $status';

  /// Never holds the key or the goal, so it is safe to log.
  @override
  String toString() => 'PlannerException: $code';
}

abstract interface class GoalPlanner {
  /// Suggests a plan. Throws a [PlannerException] when it cannot.
  Future<GoalPlan> planFor(Goal goal);
}

/// Keeps the key in the device's own safe place, never with the app's data.
abstract interface class KeyVault {
  bool get isSupported;
  Future<String?> read();
  Future<void> save(String key);
  Future<void> remove();
}

abstract interface class PlanRepository {
  /// Adds a used plan to its goal, all of it or nothing.
  Future<void> add(
    String goalId, {
    required List<Milestone> milestones,
    required Effort? system,
    required List<Task> tasks,
  });
}
