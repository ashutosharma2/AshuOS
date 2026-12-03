import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_progress_bar.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/widgets/life_area_label.dart';
import '../../../shared/widgets/sample_notice.dart';
import '../domain/goal.dart';
import 'goal_providers.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AshuPage(
    title: 'Goals',
    subtitle: 'Where you want to go, and the steps that get you there.',
    children: [
      AshuAsync<List<Goal>>(
        value: ref.watch(goalsProvider),
        what: 'your goals',
        onRetry: () => ref.invalidate(goalsProvider),
        isEmpty: (goals) => goals.isEmpty,
        empty: const AshuEmptyState(
          icon: Icons.flag_outlined,
          title: 'No goals yet',
          message:
              'A goal turns a direction you care about into something you can '
              'finish.',
        ),
        builder: (goals) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SampleNotice(),
            for (final goal in goals)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.standard),
                child: _GoalCard(goal),
              ),
          ],
        ),
      ),
    ],
  );
}

class _GoalCard extends StatelessWidget {
  const _GoalCard(this.goal);

  final Goal goal;

  @override
  Widget build(BuildContext context) => AshuCard(
    onTap: () => context.go(AppRoutes.goal(goal.id)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LifeAreaLabel(goal.area),
        const SizedBox(height: AppSpacing.compact),
        Text(goal.title, style: AppText.sectionTitle),
        const SizedBox(height: 2),
        Text(goal.why, style: AppText.secondary),
        const SizedBox(height: AppSpacing.standard),
        if (goal.milestones.isNotEmpty) ...[
          AshuProgressBar(
            value: goal.progress,
            label: goal.title,
            showPercent: false,
          ),
          const SizedBox(height: AppSpacing.compact),
        ],
        Text(
          goal.next == null
              ? goal.progressText
              : '${goal.progressText}. Next: ${goal.next!.title}',
          style: AppText.secondary,
        ),
      ],
    ),
  );
}
