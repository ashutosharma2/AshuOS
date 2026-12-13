import 'package:sembast/sembast.dart';

import '../../../core/storage/app_database.dart';
import '../../history/data/history_store.dart';
import '../../history/domain/done_entry.dart';
import '../../tasks/data/task_record.dart';
import '../domain/goal.dart';
import 'goal_record.dart';

/// Goals saved on this device.
class LocalGoalRepository implements GoalRepository {
  const LocalGoalRepository(this._database);

  final Database _database;

  @override
  Future<List<Goal>> all() async {
    final found = await Stores.goals.find(_database);
    return [
      for (final record in found) goalFromRecord(record.key, record.value),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<void> save(Goal goal) => _database.transaction((transaction) async {
    await Stores.goals.record(goal.id).put(transaction, goalToRecord(goal));
    await matchHistory(transaction, historyOfGoal(goal));
    await _changeTasks(
      transaction,
      goal.id,
      (task) =>
          task['milestoneId'] != null &&
              goal.milestone(task['milestoneId'] as String) == null
          ? {...task, 'milestoneId': null}
          : null,
    );
  });

  @override
  Future<void> delete(String id) => _database.transaction((transaction) async {
    await _changeTasks(
      transaction,
      id,
      (task) => {...task, 'goalId': null, 'milestoneId': null},
    );
    await Stores.goals.record(id).delete(transaction);
  });

  /// Rewrites the goal's tasks. [change] returns null to leave one alone.
  Future<void> _changeTasks(
    Transaction transaction,
    String goalId,
    Map<String, Object?>? Function(Map<String, Object?> task) change,
  ) async {
    final tasks = await Stores.tasks.find(
      transaction,
      finder: Finder(filter: Filter.equals('goalId', goalId)),
    );
    for (final task in tasks) {
      final changed = change(task.value);
      if (changed != null) {
        await Stores.tasks.record(task.key).put(transaction, changed);
        await matchHistory(
          transaction,
          historyOfTask(taskFromRecord(task.key, changed)),
        );
      }
    }
  }
}
