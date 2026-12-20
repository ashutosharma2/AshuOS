import '../../../shared/models/life_area.dart';
import '../../../shared/utils/dates.dart';
import 'task.dart';

/// The tasks Home shows for one day.
class TodayTasks {
  TodayTasks(List<Task> tasks, DateTime now) {
    final today = dateOnly(now);
    for (final task in tasks) {
      if (task.isDone && !task.isDoneOn(today)) continue;
      final day = task.day;
      if (day == null) {
        anyDay.add(task);
      } else if (!day.isAfter(today) || task.isDone) {
        (task.isPriority ? first : others).add(task);
      }
    }
    anyDay.sort(_priorityFirst);
  }

  /// Planned for today or earlier, and marked to do first.
  final List<Task> first = [];

  /// The rest of what is planned for today or earlier.
  final List<Task> others = [];

  /// Not planned for any day.
  final List<Task> anyDay = [];

  int get total => first.length + others.length;

  bool get isEmpty => total == 0 && anyDay.isEmpty;

  /// Everything planned for today or earlier, in order.
  Iterable<Task> get planned => first.followedBy(others);

  /// What is planned and still to do.
  Iterable<Task> get open => planned.where((task) => !task.isDone);

  int get doneCount => total - open.length;

  /// Minutes still to do, from the tasks that have an estimate.
  int get minutesLeft =>
      open.fold(0, (total, task) => total + (task.minutes ?? 0));

  /// Whether some of what is left has no estimate.
  bool get someUnknown => open.any((task) => task.minutes == null);
}

/// Tasks still to do: the soonest day first, then those without a day.
List<Task> openTasks(List<Task> tasks, {LifeArea? area}) =>
    [
      for (final task in tasks)
        if (!task.isDone && (area == null || task.area == area)) task,
    ]..sort((a, b) {
      final byDay = switch ((a.day, b.day)) {
        (null, null) => 0,
        (null, _) => 1,
        (_, null) => -1,
        (final x?, final y?) => x.compareTo(y),
      };
      return byDay != 0 ? byDay : _priorityFirst(a, b);
    });

/// Finished tasks, the latest first.
List<Task> doneTasks(List<Task> tasks, {LifeArea? area}) => [
  for (final task in tasks)
    if (task.isDone && (area == null || task.area == area)) task,
]..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));

/// One goal's tasks: those still to do, then the finished ones.
List<Task> tasksOfGoal(List<Task> tasks, String goalId) =>
    _openThenDone(tasks.where((task) => task.goalId == goalId));

/// One project's or system's tasks: those still to do, then the finished ones.
List<Task> tasksOfEffort(List<Task> tasks, String effortId) =>
    _openThenDone(tasks.where((task) => task.effortId == effortId));

List<Task> _openThenDone(Iterable<Task> tasks) {
  final own = tasks.toList();
  return [...openTasks(own), ...doneTasks(own)];
}

int _priorityFirst(Task a, Task b) {
  if (a.isPriority != b.isPriority) return a.isPriority ? -1 : 1;
  return a.createdAt.compareTo(b.createdAt);
}
