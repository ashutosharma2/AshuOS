import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/router/destinations.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/both.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/moment.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/widgets/life_area_label.dart';
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goal_providers.dart';
import '../../habits/domain/habit.dart';
import '../../habits/presentation/habit_card.dart';
import '../../habits/presentation/habit_form.dart';
import '../../habits/presentation/habit_providers.dart';
import '../../planner/presentation/planner_providers.dart';
import '../../tasks/domain/task.dart';
import '../../tasks/domain/task_lists.dart';
import '../../tasks/presentation/task_form.dart';
import '../../tasks/presentation/task_list.dart';
import '../../tasks/presentation/task_providers.dart';
import '../domain/effort.dart';
import 'effort_card.dart';
import 'effort_form.dart';
import 'effort_providers.dart';

/// One project or system and its tasks.
class EffortScreen extends ConsumerWidget {
  const EffortScreen({required this.effortId, super.key});

  final String effortId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = both(
      both(ref.watch(effortsProvider), ref.watch(tasksProvider)),
      both(ref.watch(goalsProvider), ref.watch(habitsProvider)),
    );
    final effort = value.value?.$1.$1
        .where((e) => e.id == effortId)
        .firstOrNull;
    final note = effort?.note ?? '';

    return AshuPage(
      title: effort?.title ?? 'Project or system',
      subtitle: note.isEmpty ? null : note,
      leading: AshuButton.quiet(
        label: 'Goals',
        icon: Icons.arrow_back,
        onPressed: () => context.go(Destination.goals.path),
      ),
      actions: [
        if (effort != null)
          AshuButton.secondary(
            label: 'Edit ${effort.kind.label.toLowerCase()}',
            onPressed: () async {
              final change = await editEffort(context, effort);
              if (change == EffortChange.deleted && context.mounted) {
                context.go(Destination.goals.path);
              }
            },
          ),
      ],
      children: [
        AshuAsync<((List<Effort>, List<Task>), (List<Goal>, List<Habit>))>(
          value: value,
          what: 'this page',
          onRetry: () {
            reopenDatabase(ref);
            ref
              ..invalidate(effortsProvider)
              ..invalidate(tasksProvider)
              ..invalidate(goalsProvider)
              ..invalidate(habitsProvider);
          },
          builder: (found) => effort == null
              ? const AshuEmptyState(
                  icon: Icons.task_alt,
                  title: 'This is not here',
                  message: 'It may have been removed. Go back to your goals.',
                )
              : _Detail(
                  effort,
                  tasks: tasksOfEffort(found.$1.$2, effort.id),
                  habits: habitsOfEffort(found.$2.$2, effort.id),
                  goal: found.$2.$1
                      .where((g) => g.id == effort.goalId)
                      .firstOrNull,
                ),
        ),
      ],
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail(
    this.effort, {
    required this.tasks,
    required this.habits,
    required this.goal,
  });

  final Effort effort;
  final List<Task> tasks;
  final List<Habit> habits;
  final Goal? goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        spacing: AppSpacing.large,
        runSpacing: AppSpacing.compact,
        children: [
          Text(effort.kind.label, style: AppText.metadata),
          LifeAreaLabel(effort.area),
          Text(
            effortStatus(
              context,
              effort,
              tasks: tasks,
              habits: habits,
              now: ref.watch(momentProvider),
            ),
            style: AppText.metadata,
          ),
        ],
      ),
      if (goal != null) ...[
        const SizedBox(height: AppSpacing.large),
        AshuCard(
          padding: const EdgeInsets.all(AppSpacing.standard),
          onTap: () => context.go(AppRoutes.goal(goal!.id)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Goal', style: AppText.metadata),
              const SizedBox(height: 2),
              Text(goal!.title, style: AppText.cardTitle),
            ],
          ),
        ),
      ],
      if (effort.kind == EffortKind.system) ...[
        const SizedBox(height: AppSpacing.section),
        AshuSectionHeader(
          title: 'Routine',
          action: AshuButton.quiet(
            label: 'Add habit',
            onPressed: () => addHabit(context, system: effort),
          ),
        ),
        if (habits.isEmpty)
          _NoRoutine(effort, goal)
        else
          for (final habit in habits) HabitCard(habit),
      ],
      // A system is its routine. Tasks only show when it has some.
      if (effort.kind == EffortKind.project || tasks.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.section),
        AshuSectionHeader(
          title: 'Tasks',
          action: AshuButton.quiet(
            label: 'Add task',
            onPressed: () => addTask(context, effort: effort),
          ),
        ),
        if (tasks.isEmpty)
          const Text(
            'No tasks yet. What is the next small step?',
            style: AppText.secondary,
          )
        else
          TaskList(tasks, inside: TaskPlace.effort),
      ],
      const SizedBox(height: AppSpacing.section),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: AshuButton.secondary(
          label: effort.isOpen ? effort.kind.end : effort.kind.reopen,
          onPressed: () => saveOrSay(
            context,
            ref
                .read(effortsProvider.notifier)
                .edit(
                  effort.id,
                  (now) => now.ended(
                    effort.isOpen ? ref.read(clockProvider)() : null,
                  ),
                ),
          ),
        ),
      ),
    ],
  );
}

/// Shown while a system is only a name.
class _NoRoutine extends ConsumerWidget {
  const _NoRoutine(this.system, this.goal);

  final Effort system;
  final Goal? goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canSuggest =
        system.isOpen &&
        goal != null &&
        !goal!.isDone &&
        ref.watch(keyVaultProvider).isSupported &&
        (ref.watch(hasKeyProvider).value ?? false);
    return AshuCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('No routine yet', style: AppText.cardTitle),
          const SizedBox(height: AppSpacing.micro),
          const Text(
            'A system works once it has days, and something to do each time.',
            style: AppText.secondary,
          ),
          if (canSuggest) ...[
            const SizedBox(height: AppSpacing.small),
            AshuButton.secondary(
              label: 'Suggest a routine',
              onPressed: () =>
                  context.go(AppRoutes.goalPlan(goal!.id, systemId: system.id)),
            ),
          ],
        ],
      ),
    );
  }
}
