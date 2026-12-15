import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_database.dart';
import '../../../core/utils/moment.dart';
import '../../../shared/utils/dates.dart';
import '../../efforts/presentation/effort_providers.dart';
import '../../goals/presentation/goal_providers.dart';
import '../../habits/presentation/habit_providers.dart';
import '../../history/presentation/history_providers.dart';
import '../../tasks/presentation/task_providers.dart';
import '../data/local_skip_repository.dart';
import '../domain/day_plan.dart';

final skipRepositoryProvider = FutureProvider<SkipRepository>(
  (ref) async => LocalSkipRepository(await ref.watch(databaseProvider.future)),
);

final skipsProvider = AsyncNotifierProvider<SkipsNotifier, Set<String>>(
  SkipsNotifier.new,
);

/// The suggestions turned down today.
class SkipsNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    final day = dateOnly(ref.watch(momentProvider));
    return (await ref.watch(skipRepositoryProvider.future)).skippedOn(day);
  }

  Future<void> skip(Suggestion suggestion) => ref.read(changeQueueProvider).run(
    () async {
      final repository = await ref.read(skipRepositoryProvider.future);
      await repository.skip(dateOnly(ref.read(momentProvider)), suggestion.key);
      state = AsyncData({...await future, suggestion.key});
    },
  );
}

/// Today's plan, worked out again whenever anything it is made from changes.
final dayPlanProvider = FutureProvider<DayPlan>((ref) async {
  final now = ref.watch(momentProvider);
  final tasks = ref.watch(tasksProvider.future);
  final goals = ref.watch(goalsProvider.future);
  final efforts = ref.watch(effortsProvider.future);
  final habits = ref.watch(habitsProvider.future);
  final history = ref.watch(historyProvider.future);
  final skipped = ref.watch(skipsProvider.future);
  return DayPlan(
    tasks: await tasks,
    goals: await goals,
    efforts: await efforts,
    habits: await habits,
    history: await history,
    skipped: await skipped,
    now: now,
  );
});

/// Reads everything the plan is made from again, after an error.
void retryPlan(WidgetRef ref) {
  reopenDatabase(ref);
  ref
    ..invalidate(tasksProvider)
    ..invalidate(goalsProvider)
    ..invalidate(effortsProvider)
    ..invalidate(habitsProvider)
    ..invalidate(historyProvider)
    ..invalidate(skipsProvider)
    ..invalidate(dayPlanProvider);
}
