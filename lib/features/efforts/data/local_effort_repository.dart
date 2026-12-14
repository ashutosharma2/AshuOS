import 'package:sembast/sembast.dart';

import '../../../core/storage/app_database.dart';
import '../../history/data/history_store.dart';
import '../../history/domain/done_entry.dart';
import '../../tasks/data/change_tasks.dart';
import '../domain/effort.dart';
import 'effort_record.dart';

/// Projects and systems saved on this device.
class LocalEffortRepository implements EffortRepository {
  const LocalEffortRepository(this._database);

  final Database _database;

  @override
  Future<List<Effort>> all() async {
    final found = await Stores.efforts.find(_database);
    return [
      for (final record in found) effortFromRecord(record.key, record.value),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<void> save(Effort effort) =>
      _database.transaction((transaction) async {
        await putEffort(transaction, effort);
        await changeTasks(
          transaction,
          Filter.equals('effortId', effort.id),
          (task) => task['goalId'] == effort.goalId
              ? null
              // A milestone of the old goal means nothing in the new one.
              : {...task, 'goalId': effort.goalId, 'milestoneId': null},
        );
      });

  @override
  Future<void> delete(String id) => _database.transaction((transaction) async {
    await changeTasks(
      transaction,
      Filter.equals('effortId', id),
      (task) => {...task, 'effortId': null},
    );
    await Stores.efforts.record(id).delete(transaction);
  });
}

/// Saves a project or system together with its place in the history.
Future<void> putEffort(Transaction transaction, Effort effort) async {
  await Stores.efforts
      .record(effort.id)
      .put(transaction, effortToRecord(effort));
  await matchHistory(transaction, historyOfEffort(effort));
}

/// Takes the goal away from its projects and systems.
Future<void> unlinkEfforts(Transaction transaction, String goalId) async {
  final found = await Stores.efforts.find(
    transaction,
    finder: Finder(filter: Filter.equals('goalId', goalId)),
  );
  for (final record in found) {
    await putEffort(
      transaction,
      effortFromRecord(record.key, {...record.value, 'goalId': null}),
    );
  }
}
