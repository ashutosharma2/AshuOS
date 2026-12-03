import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/destinations.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_progress_bar.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/widgets/check_mark.dart';
import '../../../shared/widgets/life_area_label.dart';
import '../../../shared/widgets/sample_notice.dart';
import '../domain/goal.dart';
import 'goal_providers.dart';

/// One goal and its milestones.
class GoalScreen extends ConsumerWidget {
  const GoalScreen({required this.goalId, super.key});

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(goalsProvider);
    final goal = goals.value?.where((g) => g.id == goalId).firstOrNull;

    return AshuPage(
      title: goal?.title ?? 'Goal',
      subtitle: goal?.why,
      leading: AshuButton.quiet(
        label: 'Goals',
        icon: Icons.arrow_back,
        onPressed: () => context.go(Destination.goals.path),
      ),
      children: [
        AshuAsync<List<Goal>>(
          value: goals,
          what: 'this goal',
          onRetry: () => ref.invalidate(goalsProvider),
          builder: (_) => goal == null
              ? const AshuEmptyState(
                  icon: Icons.flag_outlined,
                  title: 'This goal is not here',
                  message: 'It may have been removed. Go back to your goals.',
                )
              : _Detail(goal),
        ),
      ],
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.goal);

  final Goal goal;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SampleNotice(),
      Wrap(
        spacing: AppSpacing.large,
        runSpacing: AppSpacing.compact,
        children: [
          LifeAreaLabel(goal.area),
          if (goal.targetDate != null)
            Text(
              'By ${MaterialLocalizations.of(context).formatShortDate(goal.targetDate!)}',
              style: AppText.metadata,
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.large),
      if (goal.milestones.isEmpty)
        const AshuEmptyState(
          icon: Icons.signpost_outlined,
          title: 'No milestones yet',
          message: 'Milestones show how you will know you are getting closer.',
        )
      else ...[
        AshuProgressBar(value: goal.progress, label: goal.title),
        const SizedBox(height: AppSpacing.section),
        AshuSectionHeader(title: goal.progressText),
        for (final milestone in goal.milestones)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.standard),
            child: MergeSemantics(
              child: Semantics(
                checked: milestone.isDone,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CheckMark(done: milestone.isDone),
                    const SizedBox(width: AppSpacing.standard),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(milestone.title, style: AppText.label),
                          Text(
                            'Done when: ${milestone.doneWhen}',
                            style: AppText.secondary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ],
  );
}
