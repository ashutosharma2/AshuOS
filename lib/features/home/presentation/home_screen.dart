import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/router/destinations.dart';
import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/moment.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/utils/dates.dart';
import '../../goals/domain/goal.dart';
import '../../habits/presentation/routine_list.dart';
import '../../plan/domain/day_plan.dart';
import '../../plan/presentation/move_rest.dart';
import '../../plan/presentation/plan_providers.dart';
import '../../plan/presentation/suggestion_list.dart';
import '../../tasks/presentation/task_form.dart';
import '../../tasks/presentation/task_list.dart';
import '../../vision/presentation/vision_strip.dart';
import '../../wake_up/presentation/wake_up_offer.dart';
import '../../year/domain/month_view.dart';
import '../../year/presentation/year_providers.dart';
import '../domain/greeting.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(momentProvider);
    final theme = ref.watch(themesProvider).value?[monthKey(now)];
    return AshuPage(
      title: greetingFor(now),
      subtitle: [
        MaterialLocalizations.of(context).formatFullDate(now),
        if (theme != null) 'This month: $theme',
      ].join('\n'),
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
        const WakeUpOffer(),
        AshuAsync<DayPlan>(
          value: ref.watch(dayPlanProvider),
          what: 'today',
          onRetry: () => retryPlan(ref),
          isEmpty: (plan) => plan.hasNothing,
          empty: AshuEmptyState(
            icon: Icons.wb_sunny_outlined,
            title: 'Nothing here yet',
            message: 'Add a task for today, or start with a goal.',
            action: AshuButton.secondary(
              label: 'Go to goals',
              onPressed: () => context.go(Destination.goals.path),
            ),
          ),
          builder: _Today.new,
        ),
        const VisionOfTheDay(),
      ],
    );
  }
}

class _Today extends StatelessWidget {
  const _Today(this.plan);

  final DayPlan plan;

  @override
  Widget build(BuildContext context) {
    final wide =
        AppBreakpoints.forWidth(MediaQuery.sizeOf(context).width) ==
        ScreenSize.desktop;
    final work = _Work(plan);
    if (plan.nextMilestones.isEmpty) return work;
    final next = _NextMilestones(plan.nextMilestones);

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

class _Work extends ConsumerWidget {
  const _Work(this.plan);

  final DayPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = plan.today;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Brief(plan.brief),
        for (final (title, tasks) in [
          if (today.first.isNotEmpty) ('Do these first', today.first),
          if (today.others.isNotEmpty)
            (today.first.isEmpty ? 'Today' : 'Also today', today.others),
        ]) ...[
          const SizedBox(height: AppSpacing.section),
          AshuSectionHeader(title: title),
          TaskList(tasks),
        ],
        if (today.open.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.micro),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AshuButton.quiet(
              label: 'Move the rest to tomorrow',
              onPressed: () => moveRest(context, ref, today),
            ),
          ),
        ],
        for (final (title, list) in [
          if (plan.routines.isNotEmpty)
            ('Routines', RoutineList(plan.routines)),
          if (plan.suggestions.isNotEmpty)
            ('Suggested for today', SuggestionList(plan.suggestions)),
          if (plan.anyDay.isNotEmpty) ('Any day', TaskList(plan.anyDay)),
        ]) ...[
          const SizedBox(height: AppSpacing.section),
          AshuSectionHeader(title: title),
          list,
        ],
      ],
    );
  }
}

/// The day in two lines, before anything else.
class _Brief extends StatelessWidget {
  const _Brief(this.brief);

  final ({String title, String detail}) brief;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.cardPadding),
    decoration: const BoxDecoration(
      color: AppColors.accentBackground,
      borderRadius: AppRadii.largeCard,
    ),
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(brief.title, style: AppText.sectionTitle),
          const SizedBox(height: AppSpacing.micro),
          Text(
            brief.detail,
            style: AppText.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    ),
  );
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
