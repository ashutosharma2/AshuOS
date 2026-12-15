import '../../../core/storage/record_dates.dart';
import '../../../shared/models/life_area.dart';
import '../../../shared/utils/dates.dart';
import '../../efforts/domain/effort.dart';
import '../../goals/domain/goal.dart';
import '../../habits/domain/habit.dart';
import '../../tasks/domain/task.dart';

/// What kind of thing was finished.
enum DoneKind {
  task('Task'),
  milestone('Milestone'),
  goal('Goal'),
  project('Project'),
  habit('Habit');

  const DoneKind(this.label);

  final String label;
}

/// One finished thing in the history (ADR-006).
class DoneEntry {
  const DoneEntry({
    required this.kind,
    required this.id,
    required this.title,
    required this.at,
    this.area,
    this.goalId,
    this.minutes,
  });

  final DoneKind kind;

  /// The id of the task, milestone, goal or project. A habit can be done on
  /// many days, so its id ends with the day.
  final String id;
  final String title;

  /// When it was finished.
  final DateTime at;
  final LifeArea? area;

  /// The goal it belongs to. A goal has none.
  final String? goalId;

  /// How long it was expected to take.
  final int? minutes;

  String get key => doneKey(kind, id);
}

/// The one place in the history for this thing. Finishing it twice lands in
/// the same place, so it can never be counted twice.
String doneKey(DoneKind kind, String id) => '${kind.name}-$id';

/// The history this task should have: its entry, or null while it is open.
Map<String, DoneEntry?> historyOfTask(Task task) => {
  doneKey(DoneKind.task, task.id): switch (task.completedAt) {
    null => null,
    final at => DoneEntry(
      kind: DoneKind.task,
      id: task.id,
      title: task.title,
      at: at,
      area: task.area,
      goalId: task.goalId,
      minutes: task.minutes,
    ),
  },
};

/// The history this goal and its milestones should have.
Map<String, DoneEntry?> historyOfGoal(Goal goal) => {
  doneKey(DoneKind.goal, goal.id): switch (goal.completedAt) {
    null => null,
    final at => DoneEntry(
      kind: DoneKind.goal,
      id: goal.id,
      title: goal.title,
      at: at,
      area: goal.area,
    ),
  },
  for (final milestone in goal.milestones)
    doneKey(DoneKind.milestone, milestone.id): switch (milestone.completedAt) {
      null => null,
      final at => DoneEntry(
        kind: DoneKind.milestone,
        id: milestone.id,
        title: milestone.title,
        at: at,
        area: goal.area,
        goalId: goal.id,
      ),
    },
};

/// The history this project should have. A system never has any.
Map<String, DoneEntry?> historyOfEffort(Effort effort) => switch (effort.kind) {
  EffortKind.system => const {},
  EffortKind.project => {
    doneKey(DoneKind.project, effort.id): switch (effort.endedAt) {
      null => null,
      final at => DoneEntry(
        kind: DoneKind.project,
        id: effort.id,
        title: effort.title,
        at: at,
        area: effort.area,
        goalId: effort.goalId,
      ),
    },
  },
};

/// The place of one day of a habit.
String habitDayKey(String habitId, DateTime day) =>
    doneKey(DoneKind.habit, _habitDayId(habitId, day));

String _habitDayId(String habitId, DateTime day) =>
    '$habitId-${dayToRecord(day)}';

/// The habit and the day an entry stands for.
(String, DateTime) habitDayOf(DoneEntry entry) {
  final split = entry.id.length - '-2026-01-01'.length;
  return (
    entry.id.substring(0, split),
    dayFromRecord(entry.id.substring(split + 1)),
  );
}

/// The history this habit should have: one entry for each day it was done.
Map<String, DoneEntry?> historyOfHabit(Habit habit, String? goalId) => {
  for (final MapEntry(key: day, value: at) in habit.doneOn.entries)
    habitDayKey(habit.id, day): DoneEntry(
      kind: DoneKind.habit,
      id: _habitDayId(habit.id, day),
      title: habit.title,
      at: at,
      area: habit.area,
      goalId: goalId,
      minutes: habit.minutes,
    ),
};

/// The places in the history of everything that has not been deleted.
Set<String> placesOf(
  List<Task> tasks,
  List<Goal> goals,
  List<Effort> efforts,
  List<Habit> habits,
) => {
  for (final task in tasks) ...historyOfTask(task).keys,
  for (final goal in goals) ...historyOfGoal(goal).keys,
  for (final effort in efforts) ...historyOfEffort(effort).keys,
  for (final habit in habits) ...historyOfHabit(habit, null).keys,
};

/// One day and what was finished on it.
typedef DoneDay = ({DateTime day, List<DoneEntry> entries});

/// The entries by day, the latest first.
List<DoneDay> byDay(List<DoneEntry> entries) {
  final days = <DateTime, List<DoneEntry>>{};
  for (final entry in [...entries]..sort((a, b) => b.at.compareTo(a.at))) {
    days.putIfAbsent(dateOnly(entry.at), () => []).add(entry);
  }
  return [for (final day in days.entries) (day: day.key, entries: day.value)];
}

abstract interface class HistoryRepository {
  /// Everything finished that still counts.
  Future<List<DoneEntry>> all();

  /// Removes an entry for something that has been deleted. Anything that
  /// still exists is opened again instead, and its entry goes with that.
  Future<void> remove(DoneEntry entry);
}
