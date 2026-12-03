import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/router/destinations.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/both.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/utils/dates.dart';
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goal_providers.dart';
import '../../tasks/domain/duration_text.dart';
import '../../tasks/domain/task.dart';
import '../../tasks/domain/task_lists.dart';
import '../../tasks/presentation/task_form.dart';
import '../../tasks/presentation/task_list.dart';
import '../../tasks/presentation/task_providers.dart';
import '../domain/greeting.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    return AshuPage(
      title: greetingFor(now),
      subtitle: MaterialLocalizations.of(context).formatFullDate(now),
      actions: [
        AshuButton.primary(
          label: 'Add task',
          icon: Icons.add,
          onPressed: () => addTask(context, day: dateOnly(now)),
        ),
        AshuButton.quiet(
          label: 'All tasks',
          onPressed: () => context.go(AppRoutes.tasks),
        ),
      ],
      children: [
        AshuAsync<(List<Task>, List<Goal>)>(
          value: both(ref.watch(tasksProvider), ref.watch(goalsProvider)),
          what: 'today',
          onRetry: () {
            reopenDatabase(ref);
            ref
              ..invalidate(tasksProvider)
              ..invalidate(goalsProvider);
          },
          isEmpty: (found) => found.$1.isEmpty && found.$2.isEmpty,
          empty: AshuEmptyState(
            icon: Icons.wb_sunny_outlined,
            title: 'Nothing here yet',
            message: 'Add a task for today, or start with a goal.',
            action: AshuButton.secondary(
              label: 'Go to goals',
              onPressed: () => context.go(Destination.goals.path),
            ),
          ),
          builder: (found) =>
              _Today(TodayTasks(found.$1, now), _nextMilestones(found.$2)),
        ),
      ],
    );
  }
}

/// Each open goal's next milestone.
List<(Goal, Milestone)> _nextMilestones(List<Goal> goals) => [
  for (final goal in goals)
    if (!goal.isDone)
      if (goal.next case final next?) (goal, next),
];

class _Today extends StatelessWidget {
  const _Today(this.tasks, this.milestones);

  final TodayTasks tasks;
  final List<(Goal, Milestone)> milestones;

  @override
  Widget build(BuildContext context) {
    final wide =
        AppBreakpoints.forWidth(MediaQuery.sizeOf(context).width) ==
        ScreenSize.desktop;
    final work = _Work(tasks);
    if (milestones.isEmpty) return work;
    final next = _NextMilestones(milestones);

    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: work),
              const SizedBox(width: AppSpacing.section),
              SizedBox(width: AppSizes.sidePanel, child: next),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              work,
              const SizedBox(height: AppSpacing.section),
              next,
            ],
          );
  }
}

class _Work extends StatelessWidget {
  const _Work(this.tasks);

  final TodayTasks tasks;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (tasks.first.isNotEmpty) ...[
        const AshuSectionHeader(title: 'Do these first'),
        TaskList(tasks.first),
        const SizedBox(height: AppSpacing.section),
      ],
      if (tasks.others.isNotEmpty) ...[
        AshuSectionHeader(title: tasks.first.isEmpty ? 'Today' : 'Also today'),
        TaskList(tasks.others),
      ] else if (tasks.first.isEmpty) ...[
        const AshuSectionHeader(title: 'Today'),
        const Text('Nothing planned for today.', style: AppText.secondary),
      ],
      if (tasks.total > 0) ...[
        if (tasks.others.isNotEmpty) const SizedBox(height: AppSpacing.small),
        Text(_summary, style: AppText.secondary),
      ],
      if (tasks.anyDay.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.section),
        const AshuSectionHeader(title: 'Any day'),
        TaskList(tasks.anyDay),
      ],
    ],
  );

  String get _summary {
    final left = tasks.minutesLeft;
    if (tasks.doneCount == tasks.total) {
      return tasks.total == 1 ? 'Done.' : 'All ${tasks.total} done.';
    }
    final done = '${tasks.doneCount} of ${tasks.total} done.';
    if (left == 0) return done;
    final about = tasks.someUnknown ? 'At least' : 'About';
    return '$done $about ${durationText(left)} left.';
  }
}

class _NextMilestones extends StatelessWidget {
  const _NextMilestones(this.milestones);

  final List<(Goal, Milestone)> milestones;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AshuSectionHeader(title: 'Next milestones'),
      for (final (goal, milestone) in milestones)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.small),
          child: AshuCard(
            padding: const EdgeInsets.all(AppSpacing.standard),
            onTap: () => context.go(AppRoutes.goal(goal.id)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(milestone.title, style: AppText.cardTitle),
                const SizedBox(height: 2),
                Text(goal.title, style: AppText.metadata),
              ],
            ),
          ),
        ),
    ],
  );
}
