import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_database.dart';
import '../../efforts/presentation/effort_providers.dart';
import '../../numbers/presentation/number_providers.dart';
import '../../tasks/presentation/task_providers.dart';
import '../../vision/presentation/vision_providers.dart';
import '../data/local_goal_repository.dart';
import '../domain/goal.dart';

final goalRepositoryProvider = FutureProvider<GoalRepository>(
  (ref) async => LocalGoalRepository(await ref.watch(databaseProvider.future)),
);

final goalsProvider = AsyncNotifierProvider<GoalsNotifier, List<Goal>>(
  GoalsNotifier.new,
);

/// Every goal. The list changes only after a change has been saved, so the
/// screen never shows something that would be gone after a restart.
class GoalsNotifier extends AsyncNotifier<List<Goal>> {
  @override
  Future<List<Goal>> build() async =>
      (await ref.watch(goalRepositoryProvider.future)).all();

  Future<void> add(Goal goal) => _change((repository, goals) async {
    await repository.save(goal);
    return [...goals, goal];
  });

  /// Changes the goal as it is now. Does nothing if it has been removed.
  Future<void> edit(String id, Goal Function(Goal goal) edit) =>
      _change((repository, goals) async {
        final result = [
          for (final goal in goals) goal.id == id ? edit(goal) : goal,
        ];
        for (final goal in result) {
          if (goal.id == id) await repository.save(goal);
        }
        return result;
      });

  Future<void> removeMilestone(String goalId, String milestoneId) async {
    await edit(goalId, (goal) => goal.withoutMilestone(milestoneId));
    // Its tasks have just lost their link to it.
    ref.invalidate(tasksProvider);
  }

  Future<void> remove(String id) async {
    await _change((repository, goals) async {
      await repository.delete(id);
      return [
        for (final goal in goals)
          if (goal.id != id) goal,
      ];
    });
    // Everything that belonged to it has just lost its link.
    ref
      ..invalidate(tasksProvider)
      ..invalidate(effortsProvider)
      ..invalidate(visionProvider)
      ..invalidate(measuresProvider);
  }

  Future<void> _change(
    Future<List<Goal>> Function(GoalRepository repository, List<Goal> goals)
    change,
  ) => ref.read(changeQueueProvider).run(() async {
    final repository = await ref.read(goalRepositoryProvider.future);
    state = AsyncData(await change(repository, await future));
  });
}
