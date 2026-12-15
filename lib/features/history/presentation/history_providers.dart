import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_database.dart';
import '../../efforts/presentation/effort_providers.dart';
import '../../goals/presentation/goal_providers.dart';
import '../../habits/presentation/habit_providers.dart';
import '../../tasks/presentation/task_providers.dart';
import '../data/history_store.dart';
import '../domain/done_entry.dart';

final historyRepositoryProvider = FutureProvider<HistoryRepository>(
  (ref) async =>
      LocalHistoryRepository(await ref.watch(databaseProvider.future)),
);

final historyProvider = AsyncNotifierProvider<HistoryNotifier, List<DoneEntry>>(
  HistoryNotifier.new,
);

/// Everything finished that still counts.
class HistoryNotifier extends AsyncNotifier<List<DoneEntry>> {
  @override
  Future<List<DoneEntry>> build() async {
    // Saving any of these can change the history, so read it again.
    ref
      ..watch(tasksProvider)
      ..watch(goalsProvider)
      ..watch(effortsProvider)
      ..watch(habitsProvider);
    return (await ref.watch(historyRepositoryProvider.future)).all();
  }

  /// Takes an entry out. Something that still exists is opened again, so the
  /// history and the thing itself never disagree.
  Future<void> takeOut(DoneEntry entry) async {
    final tasks = await ref.read(tasksProvider.future);
    final goals = await ref.read(goalsProvider.future);
    final efforts = await ref.read(effortsProvider.future);
    final habits = await ref.read(habitsProvider.future);
    if (!placesOf(tasks, goals, efforts, habits).contains(entry.key)) {
      await ref.read(changeQueueProvider).run(() async {
        await (await ref.read(historyRepositoryProvider.future)).remove(entry);
      });
      ref.invalidateSelf();
      return;
    }
    switch (entry.kind) {
      case DoneKind.task:
        await ref.read(tasksProvider.notifier).setDone(entry.id, done: false);
      case DoneKind.goal:
        await ref
            .read(goalsProvider.notifier)
            .edit(entry.id, (goal) => goal.finished(null));
      case DoneKind.habit:
        final (habitId, day) = habitDayOf(entry);
        await ref.read(habitsProvider.notifier).tick(habitId, day, done: false);
      case DoneKind.project:
        await ref
            .read(effortsProvider.notifier)
            .edit(entry.id, (effort) => effort.ended(null));
      case DoneKind.milestone:
        final goal = goals.firstWhere((g) => g.milestone(entry.id) != null);
        await ref
            .read(goalsProvider.notifier)
            .edit(
              goal.id,
              (goal) => switch (goal.milestone(entry.id)) {
                final milestone? => goal.withMilestone(
                  milestone.finished(null),
                ),
                null => goal,
              },
            );
    }
  }
}
