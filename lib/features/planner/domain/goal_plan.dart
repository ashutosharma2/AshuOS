import '../../../core/utils/check_text.dart';
import '../../../shared/utils/dates.dart';
import '../../efforts/domain/effort.dart';
import '../../goals/domain/goal.dart';
import '../../habits/domain/habit.dart';
import '../../tasks/domain/task.dart';

/// A suggested checkpoint for a goal.
class PlannedMilestone {
  const PlannedMilestone({required this.title, required this.doneWhen});

  final String title;
  final String doneWhen;
}

/// Something a suggested system does again and again.
class PlannedHabit {
  const PlannedHabit({
    required this.title,
    required this.days,
    required this.minutes,
    required this.steps,
    required this.smallVersion,
  });

  final String title;

  /// Days of the week, where 1 is Monday.
  final List<int> days;
  final int minutes;
  final List<String> steps;
  final String smallVersion;
}

/// A suggested system: a name, what it is for, and the habits that run it.
class PlannedSystem {
  const PlannedSystem({
    required this.title,
    required this.purpose,
    required this.habits,
  });

  final String title;
  final String purpose;
  final List<PlannedHabit> habits;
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
  final plannedSystem = _system(system);
  if (plannedSystem == null) return null;
  return GoalPlan(
    milestones: plannedMilestones,
    system: plannedSystem,
    tasks: plannedTasks,
  );
}

PlannedSystem? _system(Map<Object?, Object?> system) {
  final title = _title(system['title']);
  final purpose = _note(system['purpose']);
  final habits = system['habits'];
  if (title == null || purpose == null || habits is! List) return null;
  if (habits.isEmpty || habits.length > 4) return null;

  final planned = <PlannedHabit>[];
  for (final item in habits) {
    if (item is! Map) return null;
    final title = _title(item['title']);
    final smallVersion = _note(item['small_version']);
    final minutes = item['minutes'];
    final days = item['days'];
    final steps = item['steps'];
    if (title == null || smallVersion == null || minutes is! int) return null;
    if (minutes < 5 || minutes > 240 || days is! List || steps is! List) {
      return null;
    }
    final numbers = {
      for (final day in days) weekdayNames.indexOf('$day') + 1,
    }.toList()..sort();
    if (numbers.isEmpty || numbers.first == 0) return null;
    final texts = [for (final step in steps) _title(step)];
    if (texts.isEmpty || texts.contains(null)) return null;
    planned.add(
      PlannedHabit(
        title: title,
        days: numbers,
        minutes: minutes,
        steps: texts.nonNulls.take(maxSteps).toList(),
        smallVersion: smallVersion,
      ),
    );
  }
  return PlannedSystem(title: title, purpose: purpose, habits: planned);
}

/// Too long is no reason to lose a whole plan that was paid for, so a long
/// text is shortened. An empty or missing one still is.
String? _title(Object? value) => _text(value, maxTitleLength);

String? _note(Object? value) => _text(value, maxNoteLength);

String? _text(Object? value, int limit) =>
    value is String && value.trim().isNotEmpty
    ? shorten(value.trim(), limit)
    : null;

/// Everything a used plan adds. [newId] gives each thing its own id. With
/// [into], the habits go into that system, and nothing else is added.
({
  List<Milestone> milestones,
  Effort? system,
  List<Habit> habits,
  List<Task> tasks,
})
whatToAdd(
  GoalPlan plan,
  Goal goal, {
  required DateTime now,
  required String Function() newId,
  String? into,
}) {
  final milestones = [
    if (into == null)
      for (final milestone in plan.milestones)
        Milestone(
          id: newId(),
          title: milestone.title,
          doneWhen: milestone.doneWhen,
        ),
  ];
  final planned = plan.system;
  final system = planned == null || into != null
      ? null
      : Effort(
          id: newId(),
          kind: EffortKind.system,
          title: planned.title,
          note: planned.purpose,
          area: goal.area,
          goalId: goal.id,
          createdAt: now,
        );
  // The first steps serve whatever comes next, which may be a milestone the
  // goal already had.
  final next = goal.next ?? milestones.firstOrNull;
  // Keeps the suggested order.
  DateTime inOrder(int i) => now.add(Duration(milliseconds: i));
  return (
    milestones: milestones,
    system: system,
    habits: [
      for (final (i, habit) in (planned?.habits ?? const []).indexed)
        Habit(
          id: newId(),
          title: habit.title,
          area: goal.area,
          days: habit.days,
          effortId: into ?? system!.id,
          minutes: habit.minutes,
          steps: habit.steps,
          smallVersion: habit.smallVersion,
          createdAt: inOrder(i),
        ),
    ],
    tasks: [
      if (into == null)
        for (final (i, task) in plan.tasks.indexed)
          Task(
            id: newId(),
            title: task.title,
            minutes: task.minutes,
            day: addDays(dateOnly(now), task.inDays),
            area: goal.area,
            goalId: goal.id,
            milestoneId: next?.id,
            createdAt: inOrder(i),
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
    required List<Habit> habits,
    required List<Task> tasks,
  });
}
