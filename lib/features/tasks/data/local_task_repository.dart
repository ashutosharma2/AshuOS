import 'package:sembast/sembast.dart';

import '../../../core/storage/app_database.dart';
import '../../history/data/history_store.dart';
import '../../history/domain/done_entry.dart';
import '../domain/task.dart';
import 'task_record.dart';

/// Tasks saved on this device.
class LocalTaskRepository implements TaskRepository {
  const LocalTaskRepository(this._database);

  final Database _database;

  @override
  Future<List<Task>> all() async {
    final found = await Stores.tasks.find(_database);
    return [
      for (final record in found) taskFromRecord(record.key, record.value),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<void> save(Task task) => saveAll([task]);

  @override
  Future<void> saveAll(List<Task> tasks) => _database.transaction((
    transaction,
  ) async {
    for (final task in tasks) {
      await Stores.tasks.record(task.id).put(transaction, taskToRecord(task));
      await matchHistory(transaction, historyOfTask(task));
    }
  });

  @override
  Future<void> delete(String id) async {
    await Stores.tasks.record(id).delete(_database);
  }
}
