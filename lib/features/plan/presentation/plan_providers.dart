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

  Future<void> skip(Suggestion suggestion) => _change(
    (repository, day) => repository.skip(day, suggestion.key),
    (skips) => {...skips, suggestion.key},
  );

  /// Stops suggesting things today, or starts again.
  Future<void> closeDay({required bool closed}) => _change(
    (repository, day) => closed
        ? repository.skip(day, wholeDay)
        : repository.unskip(day, wholeDay),
    (skips) => closed ? {...skips, wholeDay} : skips.difference({wholeDay}),
  );

  Future<void> _change(
    Future<void> Function(SkipRepository repository, DateTime day) save,
    Set<String> Function(Set<String> skips) change,
  ) => ref.read(changeQueueProvider).run(() async {
    await save(
      await ref.read(skipRepositoryProvider.future),
      dateOnly(ref.read(momentProvider)),
    );
    state = AsyncData(change(await future));
  });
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
