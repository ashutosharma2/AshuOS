import 'package:sembast/sembast.dart';

import '../../../core/storage/app_database.dart';
import '../../history/data/history_store.dart';
import '../../history/domain/done_entry.dart';
import 'task_record.dart';

/// Rewrites the tasks that match [filter], and their places in the history.
/// [change] returns null to leave a task alone.
Future<void> changeTasks(
  Transaction transaction,
  Filter filter,
  Map<String, Object?>? Function(Map<String, Object?> task) change,
) async {
  final tasks = await Stores.tasks.find(
    transaction,
    finder: Finder(filter: filter),
  );
  for (final task in tasks) {
    final changed = change(task.value);
    if (changed == null) continue;
    await Stores.tasks.record(task.key).put(transaction, changed);
    await matchHistory(
      transaction,
      historyOfTask(taskFromRecord(task.key, changed)),
    );
  }
}
