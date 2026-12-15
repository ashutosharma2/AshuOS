import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/moment.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/utils/dates.dart';
import '../../../shared/utils/day_text.dart';
import '../../../shared/widgets/check_mark.dart';
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goal_providers.dart';
import '../../habits/domain/habit.dart';
import '../../tasks/domain/duration_text.dart';
import '../domain/goal_plan.dart';
import 'planner_providers.dart';

/// Makes a plan for a goal as soon as it opens, and lets the person choose
/// what to keep.
class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({required this.goalId, this.systemId, super.key});

  final String goalId;

  /// Set when only a routine for this system is wanted.
  final String? systemId;

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      // A goal that cannot be read shows its own error below.
      final goals = await ref
          .read(goalsProvider.future)
          .catchError((_) => const <Goal>[]);
      if (!mounted || ref.read(goalPlanProvider(widget.goalId)) != null) return;
      final goal = goals.where((g) => g.id == widget.goalId).firstOrNull;
      if (goal != null) _ask(goal);
    });
  }

  void _ask(Goal goal) =>
      ref.read(goalPlanProvider(widget.goalId).notifier).ask(goal);

  /// Back to where this was opened from.
  void _leave() => context.go(switch (widget.systemId) {
    null => AppRoutes.goal(widget.goalId),
    final id => AppRoutes.effort(id),
  });

  @override
  Widget build(BuildContext context) {
    final goals = ref.watch(goalsProvider);
    final goal = goals.value?.where((g) => g.id == widget.goalId).firstOrNull;
    final plan = ref.watch(goalPlanProvider(widget.goalId));

    return AshuPage(
      title: widget.systemId == null ? 'Your plan' : 'Your routine',
      subtitle: goal?.title,
      leading: AshuButton.quiet(
        label: widget.systemId == null ? 'Goal' : 'System',
        icon: Icons.arrow_back,
        onPressed: _leave,
      ),
      children: [
        AshuAsync<List<Goal>>(
          value: goals,
          what: 'this goal',
          onRetry: () {
            reopenDatabase(ref);
            ref.invalidate(goalsProvider);
          },
          builder: (_) {
            if (goal == null) {
              return const AshuEmptyState(
                icon: Icons.flag_outlined,
                title: 'This goal is not here',
                message: 'It may have been removed. Go back to your goals.',
              );
            }
            return switch (plan) {
              AsyncData(:final value) => _Proposal(
                value,
                key: ObjectKey(value),
                routineOnly: widget.systemId != null,
                onAgain: () => _ask(goal),
                onTurnDown: () {
                  ref.read(goalPlanProvider(goal.id).notifier).turnDown();
                  _leave();
                },
                onUse: (chosen) async {
                  final used = await saveOrSay(
                    context,
                    ref
                        .read(goalPlanProvider(goal.id).notifier)
                        .use(chosen, into: widget.systemId),
                  );
                  if (used && mounted) _leave();
                },
              ),
              AsyncError(:final error) => _Problem(
                error is PlannerException
                    ? error
                    : const PlannerException(PlannerProblem.unexpected),
                onRetry: () => _ask(goal),
              ),
              _ => const _Working(),
            };
          },
        ),
      ],
    );
  }
}

class _Working extends StatelessWidget {
  const _Working();

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      AshuLoadingState(label: 'Making your plan'),
      Text(
        'Making your plan. This usually takes a few seconds.',
        style: AppText.secondary,
        textAlign: TextAlign.center,
      ),
    ],
  );
}

class _Problem extends StatelessWidget {
  const _Problem(this.error, {required this.onRetry});

  final PlannerException error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final problem = error.problem;
    final (title, message) = switch (problem) {
      PlannerProblem.noKey => (
        'Your key is missing',
        'AshuOS needs your own key to make plans.',
      ),
      PlannerProblem.badKey => (
        'Your key was not accepted',
        'It may be mistyped, or switched off in your account.',
      ),
      PlannerProblem.noCredit => (
        'Your AI account has no credit',
        'Add some in the account your key belongs to, then try again.',
      ),
      PlannerProblem.busy => (
        'The planner is busy',
        'Your goal is saved. Try again in a minute.',
      ),
      PlannerProblem.offline => (
        'No internet',
        'Your goal is saved. Try again when you are online.',
      ),
      PlannerProblem.refused => (
        'No plan for this goal',
        'The planner declined this one. You can add the steps yourself.',
      ),
      PlannerProblem.unreadable => (
        'The plan came back damaged',
        'This try still cost a few cents. Your goal is saved. Try once more, '
            'or add the steps yourself. Code: ${error.code}.',
      ),
      PlannerProblem.unexpected => (
        'Something in AshuOS went wrong',
        'Your goal is saved. Trying again may not help. '
            'Code: ${error.code}.',
      ),
    };
    final aboutKey =
        problem == PlannerProblem.noKey || problem == PlannerProblem.badKey;
    return AshuErrorState(
      title: title,
      message: message,
      retryLabel: aboutKey ? 'Check the key' : 'Try again',
      onRetry: aboutKey ? () => context.go(AppRoutes.planner) : onRetry,
    );
  }
}

class _Proposal extends ConsumerStatefulWidget {
  const _Proposal(
    this.plan, {
    required this.routineOnly,
    required this.onUse,
    required this.onAgain,
    required this.onTurnDown,
    super.key,
  });

  final GoalPlan plan;
  final bool routineOnly;
  final Future<void> Function(GoalPlan chosen) onUse;
  final VoidCallback onAgain;
  final VoidCallback onTurnDown;

  @override
  ConsumerState<_Proposal> createState() => _ProposalState();
}

class _ProposalState extends ConsumerState<_Proposal> {
  /// Everything is kept until it is taken out.
  final _out = <Object>{};
  bool _saving = false;

  GoalPlan get _chosen {
    final plan = widget.plan;
    final habits = [
      for (final habit in plan.system?.habits ?? const <PlannedHabit>[])
        if (!_out.contains(habit)) habit,
    ];
    return GoalPlan(
      milestones: [
        if (!widget.routineOnly)
          for (final milestone in plan.milestones)
            if (!_out.contains(milestone)) milestone,
      ],
      // A system without a habit would be only a name.
      system: habits.isEmpty
          ? null
          : PlannedSystem(
              title: plan.system!.title,
              purpose: plan.system!.purpose,
              habits: habits,
            ),
      tasks: [
        if (!widget.routineOnly)
          for (final task in plan.tasks)
            if (!_out.contains(task)) task,
      ],
    );
  }

  Future<void> _use() async {
    setState(() => _saving = true);
    await widget.onUse(_chosen);
    if (mounted) setState(() => _saving = false);
  }

  Widget _row(Object item, String title, String detail) => _Choice(
    title: title,
    detail: detail,
    kept: !_out.contains(item),
    onChanged: (kept) =>
        setState(() => kept ? _out.remove(item) : _out.add(item)),
  );

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final now = ref.watch(momentProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Suggested by AI, so check it. Take out what does not fit. Nothing '
          'is saved until you use it.',
          style: AppText.secondary,
        ),
        for (final (title, note, rows) in [
          if (!widget.routineOnly)
            (
              'First tasks',
              null,
              [
                for (final task in plan.tasks)
                  _row(
                    task,
                    task.title,
                    '${dayText(context, addDays(now, task.inDays), now)}, '
                    '${durationText(task.minutes)}',
                  ),
              ],
            ),
          if (plan.system case final system?)
            (
              widget.routineOnly ? 'Routine' : 'System: ${system.title}',
              system.purpose,
              [
                for (final habit in system.habits)
                  _row(habit, habit.title, _routineText(habit)),
              ],
            ),
          if (!widget.routineOnly)
            (
              'Milestones',
              null,
              [
                for (final milestone in plan.milestones)
                  _row(
                    milestone,
                    milestone.title,
                    'Done when: ${milestone.doneWhen}',
                  ),
              ],
            ),
        ]) ...[
          const SizedBox(height: AppSpacing.section),
          AshuSectionHeader(title: title),
          if (note != null) ...[
            Text(note, style: AppText.secondary),
            const SizedBox(height: AppSpacing.small),
          ],
          AshuCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, row) in rows.indexed) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AppColors.borderSubtle),
                  row,
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.section),
        Wrap(
          spacing: AppSpacing.small,
          runSpacing: AppSpacing.small,
          children: [
            AshuButton.primary(
              label: widget.routineOnly ? 'Use this routine' : 'Use this plan',
              busy: _saving,
              onPressed: _chosen.isEmpty ? null : _use,
            ),
            AshuButton.secondary(
              label: 'Make another',
              onPressed: _saving ? null : widget.onAgain,
            ),
            AshuButton.quiet(
              label: 'No thanks',
              onPressed: _saving ? null : widget.onTurnDown,
            ),
          ],
        ),
      ],
    );
  }
}

/// When a habit happens, what to do each time, and its small version.
String _routineText(PlannedHabit habit) => [
  '${daysIn(habit.days)}, ${durationText(habit.minutes)}',
  for (final (i, step) in habit.steps.indexed) '${i + 1}. $step',
  'Hard day? ${habit.smallVersion}',
].join('\n');

/// One part of the plan, kept or taken out with a tap.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.detail,
    required this.kept,
    required this.onChanged,
  });

  final String title;
  final String detail;
  final bool kept;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    checked: kept,
    label: '$title. $detail',
    onTap: () => onChanged(!kept),
    excludeSemantics: true,
    child: InkWell(
      onTap: () => onChanged(!kept),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.small),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CheckMark(done: kept),
            const SizedBox(width: AppSpacing.standard),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppText.label.copyWith(
                      color: kept
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(detail, style: AppText.secondary),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
