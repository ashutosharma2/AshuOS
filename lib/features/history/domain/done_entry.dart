import '../../../shared/models/life_area.dart';
import '../../../shared/utils/dates.dart';
import '../../goals/domain/goal.dart';
import '../../tasks/domain/task.dart';

/// What kind of thing was finished.
enum DoneKind {
  task('Task'),
  milestone('Milestone'),
  goal('Goal');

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

  /// The id of the task, milestone or goal.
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

/// Whether the finished thing has not been deleted since.
bool stillThere(DoneEntry entry, List<Task> tasks, List<Goal> goals) =>
    switch (entry.kind) {
      DoneKind.task => tasks.any((task) => task.id == entry.id),
      DoneKind.goal => goals.any((goal) => goal.id == entry.id),
      DoneKind.milestone => goals.any(
        (goal) => goal.milestone(entry.id) != null,
      ),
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
