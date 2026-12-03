import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_database.dart';
import '../../../core/utils/clock.dart';
import '../data/local_task_repository.dart';
import '../domain/task.dart';

final taskRepositoryProvider = FutureProvider<TaskRepository>(
  (ref) async => LocalTaskRepository(await ref.watch(databaseProvider.future)),
);

final tasksProvider = AsyncNotifierProvider<TasksNotifier, List<Task>>(
  TasksNotifier.new,
);

/// Every task. The list changes only after a change has been saved, so the
/// screen never shows something that would be gone after a restart.
class TasksNotifier extends AsyncNotifier<List<Task>> {
  @override
  Future<List<Task>> build() async =>
      (await ref.watch(taskRepositoryProvider.future)).all();

  /// Adds a task, or replaces the one with the same id.
  Future<void> save(Task task) => _change((repository, tasks) async {
    await repository.save(task);
    return tasks.any((t) => t.id == task.id)
        ? [for (final t in tasks) t.id == task.id ? task : t]
        : [...tasks, task];
  });

  Future<void> setDone(String id, {required bool done}) =>
      _change((repository, tasks) async {
        final now = ref.read(clockProvider)();
        final result = [
          for (final task in tasks)
            task.id == id && task.isDone != done
                ? task.finished(done ? now : null)
                : task,
        ];
        for (final task in result) {
          if (task.id == id) await repository.save(task);
        }
        return result;
      });

  Future<void> remove(String id) => _change((repository, tasks) async {
    await repository.delete(id);
    return [
      for (final task in tasks)
        if (task.id != id) task,
    ];
  });

  Future<void> _change(
    Future<List<Task>> Function(TaskRepository repository, List<Task> tasks)
    change,
  ) => ref.read(changeQueueProvider).run(() async {
    final repository = await ref.read(taskRepositoryProvider.future);
    state = AsyncData(await change(repository, await future));
  });
}
