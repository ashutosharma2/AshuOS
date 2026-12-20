import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/router/destinations.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/both.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_progress_bar.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/widgets/life_area_label.dart';
import '../../../shared/widgets/tick_row.dart';
import '../../efforts/domain/effort.dart';
import '../../efforts/presentation/effort_card.dart';
import '../../efforts/presentation/effort_form.dart';
import '../../efforts/presentation/effort_providers.dart';
import '../../numbers/presentation/number_list.dart';
import '../../planner/presentation/plan_offer.dart';
import '../../tasks/domain/task.dart';
import '../../tasks/domain/task_lists.dart';
import '../../tasks/presentation/task_form.dart';
import '../../tasks/presentation/task_list.dart';
import '../../tasks/presentation/task_providers.dart';
import '../../vision/presentation/vision_strip.dart';
import '../domain/goal.dart';
import 'goal_form.dart';
import 'goal_providers.dart';
import 'milestone_form.dart';

/// One goal, its milestones, its projects and systems, and its tasks.
class GoalScreen extends ConsumerWidget {
  const GoalScreen({required this.goalId, super.key});

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = both(
      both(ref.watch(goalsProvider), ref.watch(tasksProvider)),
      ref.watch(effortsProvider),
    );
    final goal = value.value?.$1.$1.where((g) => g.id == goalId).firstOrNull;
    final why = goal?.why ?? '';

    return AshuPage(
      title: goal?.title ?? 'Goal',
      subtitle: why.isEmpty ? null : why,
      leading: AshuButton.quiet(
        label: 'Goals',
        icon: Icons.arrow_back,
        onPressed: () => context.go(Destination.goals.path),
      ),
      actions: [
        if (goal != null)
          AshuButton.secondary(
            label: 'Edit goal',
            onPressed: () async {
              final change = await editGoal(context, goal);
              if (change == GoalChange.deleted && context.mounted) {
                context.go(Destination.goals.path);
              }
            },
          ),
      ],
      children: [
        AshuAsync<((List<Goal>, List<Task>), List<Effort>)>(
          value: value,
          what: 'this goal',
          onRetry: () {
            reopenDatabase(ref);
            ref
              ..invalidate(goalsProvider)
              ..invalidate(tasksProvider)
              ..invalidate(effortsProvider);
          },
          builder: (found) => goal == null
              ? const AshuEmptyState(
                  icon: Icons.flag_outlined,
                  title: 'This goal is not here',
                  message: 'It may have been removed. Go back to your goals.',
                )
              : _Detail(goal, tasksOfGoal(found.$1.$2, goal.id), [
                  for (final effort in found.$2)
                    if (effort.goalId == goal.id) effort,
                ]),
        ),
      ],
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail(this.goal, this.tasks, this.efforts);

  final Goal goal;
  final List<Task> tasks;
  final List<Effort> efforts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dates = MaterialLocalizations.of(context);
    final done = goal.completedAt;

    void change(Goal Function(Goal goal) edit) => saveOrSay(
      context,
      ref.read(goalsProvider.notifier).edit(goal.id, edit),
    );
    DateTime now() => ref.read(clockProvider)();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.large,
          runSpacing: AppSpacing.compact,
          children: [
            LifeAreaLabel(goal.area),
            if (done != null)
              Text(
                'Finished ${dates.formatShortDate(done)}',
                style: AppText.metadata.copyWith(color: AppColors.accent),
              )
            else if (goal.targetDate != null)
              Text(
                'By ${dates.formatShortDate(goal.targetDate!)}',
                style: AppText.metadata,
              ),
          ],
        ),
        if (goal.milestones.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.large),
          AshuProgressBar(value: goal.progress, label: goal.title),
        ],
        GoalInspiration(goal.id),
        const SizedBox(height: AppSpacing.section),
        AshuSectionHeader(
          title: goal.milestones.isEmpty ? 'Milestones' : goal.progressText,
          action: AshuButton.quiet(
            label: 'Add milestone',
            onPressed: () => addMilestone(context, goal.id),
          ),
        ),
        if (goal.milestones.isEmpty)
          const Text(
            'No milestones yet. They show you are getting closer.',
            style: AppText.secondary,
          )
        else
          AshuCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, milestone) in goal.milestones.indexed) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AppColors.borderSubtle),
                  _MilestoneRow(
                    milestone,
                    onDone: (isDone) => change(
                      (goal) => switch (goal.milestone(milestone.id)) {
                        final current? => goal.withMilestone(
                          current.finished(isDone ? now() : null),
                        ),
                        null => goal,
                      },
                    ),
                    onOpen: () => editMilestone(context, goal.id, milestone),
                  ),
                ],
              ],
            ),
          ),
        PlanOffer(goal),
        GoalNumbers(goal.id),
        const SizedBox(height: AppSpacing.section),
        const AshuSectionHeader(title: 'Projects and systems'),
        // The open ones first.
        for (final open in [true, false])
          for (final effort in efforts)
            if (effort.isOpen == open)
              EffortCard(effort, tasks: tasksOfEffort(tasks, effort.id)),
        if (efforts.isEmpty)
          const Text(
            'A project has an end. A system keeps going.',
            style: AppText.secondary,
          ),
        Wrap(
          spacing: AppSpacing.compact,
          children: [
            for (final kind in EffortKind.values)
              AshuButton.quiet(
                label: 'Add ${kind.label.toLowerCase()}',
                icon: Icons.add,
                onPressed: () async {
                  final id = await addEffort(context, kind, goal: goal);
                  if (id != null && context.mounted) {
                    context.go(AppRoutes.effort(id));
                  }
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.section),
        AshuSectionHeader(
          title: 'Tasks',
          action: AshuButton.quiet(
            label: 'Add task',
            onPressed: () => addTask(context, goal: goal),
          ),
        ),
        if (tasks.isEmpty)
          const Text(
            'No tasks yet. What is the next small step?',
            style: AppText.secondary,
          )
        else
          TaskList(tasks, inside: TaskPlace.goal),
        const SizedBox(height: AppSpacing.section),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AshuButton.secondary(
            label: done == null ? 'Mark goal as finished' : 'Open goal again',
            onPressed: () =>
                change((goal) => goal.finished(done == null ? now() : null)),
          ),
        ),
      ],
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow(
    this.milestone, {
    required this.onDone,
    required this.onOpen,
  });

  final Milestone milestone;
  final ValueChanged<bool> onDone;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final doneWhen = milestone.doneWhen.isEmpty
        ? null
        : 'Done when: ${milestone.doneWhen}';
    return TickRow(
      title: milestone.title,
      done: milestone.isDone,
      details: [?doneWhen],
      onDone: onDone,
      onOpen: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(milestone.title, style: AppText.label),
          if (doneWhen != null) Text(doneWhen, style: AppText.secondary),
        ],
      ),
    );
  }
}
