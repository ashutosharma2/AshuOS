import 'package:sembast/sembast.dart';

import '../../../core/storage/app_database.dart';
import '../../efforts/data/local_effort_repository.dart';
import '../../history/data/history_store.dart';
import '../../history/domain/done_entry.dart';
import '../../tasks/data/change_tasks.dart';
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
    await changeTasks(
      transaction,
      Filter.equals('goalId', goal.id),
      (task) =>
          task['milestoneId'] != null &&
              goal.milestone(task['milestoneId'] as String) == null
          ? {...task, 'milestoneId': null}
          : null,
    );
  });

  @override
  Future<void> delete(String id) => _database.transaction((transaction) async {
    await unlinkEfforts(transaction, id);
    await changeTasks(
      transaction,
      Filter.equals('goalId', id),
      (task) => {...task, 'goalId': null, 'milestoneId': null},
    );
    await _unlink(transaction, Stores.vision, id);
    await _unlink(transaction, Stores.numbers, id);
    await Stores.goals.record(id).delete(transaction);
  });
}

/// Takes the goal away from the records of a kind that has no history.
Future<void> _unlink(
  Transaction transaction,
  StoreRef<String, Map<String, Object?>> store,
  String goalId,
) => store.update(transaction, {
  'goalId': null,
}, finder: Finder(filter: Filter.equals('goalId', goalId)));
