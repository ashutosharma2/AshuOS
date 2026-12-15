import 'package:sembast/sembast.dart';

import '../../../core/storage/app_database.dart';
import '../../efforts/data/local_effort_repository.dart';
import '../../efforts/domain/effort.dart';
import '../../goals/data/goal_record.dart';
import '../../goals/domain/goal.dart';
import '../../habits/data/local_habit_repository.dart';
import '../../habits/domain/habit.dart';
import '../../tasks/data/task_record.dart';
import '../../tasks/domain/task.dart';
import '../domain/goal_plan.dart';

/// Saves a used plan on this device in one go, so it is never half there.
class LocalPlanRepository implements PlanRepository {
  const LocalPlanRepository(this._database);

  final Database _database;

  @override
  Future<void> add(
    String goalId, {
    required List<Milestone> milestones,
    required Effort? system,
    required List<Habit> habits,
    required List<Task> tasks,
  }) => _database.transaction((transaction) async {
    final record = Stores.goals.record(goalId);
    final saved = await record.get(transaction);
    if (saved == null) throw StateError('The goal has been removed.');
    // The goal as it is now, not as it was when the plan was asked for.
    var goal = goalFromRecord(goalId, saved);
    for (final milestone in milestones) {
      goal = goal.withMilestone(milestone);
    }
    await record.put(transaction, goalToRecord(goal));
    if (system != null) await putEffort(transaction, system);
    for (final habit in habits) {
      await putHabit(transaction, habit);
    }
    for (final task in tasks) {
      await Stores.tasks.record(task.id).put(transaction, taskToRecord(task));
    }
  });
}
