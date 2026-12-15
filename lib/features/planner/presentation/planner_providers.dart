import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_database.dart';
import '../../../core/utils/clock.dart';
import '../../../shared/utils/new_id.dart';
import '../../efforts/presentation/effort_providers.dart';
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goal_providers.dart';
import '../../habits/presentation/habit_providers.dart';
import '../../tasks/presentation/task_providers.dart';
import '../data/api_planner.dart';
import '../data/device_key_vault.dart';
import '../data/local_plan_repository.dart';
import '../domain/goal_plan.dart';

final keyVaultProvider = Provider<KeyVault>((ref) => const DeviceKeyVault());

final goalPlannerProvider = Provider<GoalPlanner>(
  (ref) => ApiPlanner(ref.watch(keyVaultProvider)),
);

final planRepositoryProvider = FutureProvider<PlanRepository>(
  (ref) async => LocalPlanRepository(await ref.watch(databaseProvider.future)),
);

final hasKeyProvider = AsyncNotifierProvider<HasKeyNotifier, bool>(
  HasKeyNotifier.new,
);

/// Whether a key is saved. The key itself never leaves the vault for a screen.
class HasKeyNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async =>
      await ref.watch(keyVaultProvider).read() != null;

  Future<void> save(String key) async {
    await ref.read(keyVaultProvider).save(key);
    state = const AsyncData(true);
  }

  Future<void> remove() async {
    await ref.read(keyVaultProvider).remove();
    state = const AsyncData(false);
  }
}

final goalPlanProvider =
    NotifierProvider.family<GoalPlanNotifier, AsyncValue<GoalPlan>?, String>(
      GoalPlanNotifier.new,
    );

/// The plan suggested for one goal, or null when none has been asked for.
///
/// It is kept until it is used or turned down, because asking again costs
/// money. It is never asked for twice at the same time.
class GoalPlanNotifier extends Notifier<AsyncValue<GoalPlan>?> {
  GoalPlanNotifier(this.goalId);

  final String goalId;

  @override
  AsyncValue<GoalPlan>? build() => null;

  Future<void> ask(Goal goal) async {
    if (state is AsyncLoading) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(goalPlannerProvider).planFor(goal),
    );
  }

  /// Adds the chosen parts to the goal, or only the routine to the system
  /// [into].
  Future<void> use(GoalPlan chosen, {String? into}) async {
    final goals = await ref.read(goalsProvider.future);
    final goal = goals.firstWhere((goal) => goal.id == goalId);
    final added = whatToAdd(
      chosen,
      goal,
      now: ref.read(clockProvider)(),
      newId: newId,
      into: into,
    );
    await ref.read(changeQueueProvider).run(() async {
      await (await ref.read(planRepositoryProvider.future)).add(
        goalId,
        milestones: added.milestones,
        system: added.system,
        habits: added.habits,
        tasks: added.tasks,
      );
    });
    ref
      ..invalidate(goalsProvider)
      ..invalidate(effortsProvider)
      ..invalidate(habitsProvider)
      ..invalidate(tasksProvider);
    state = null;
  }

  void turnDown() => state = null;
}
