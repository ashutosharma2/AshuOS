import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../goals/domain/goal.dart';
import 'planner_providers.dart';

/// Offers to plan a goal: a card while the goal is empty, a quiet button once
/// it has milestones.
class PlanOffer extends ConsumerWidget {
  const PlanOffer(this.goal, {super.key});

  final Goal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasKey = ref.watch(hasKeyProvider).value;
    if (goal.isDone ||
        hasKey == null ||
        !ref.watch(keyVaultProvider).isSupported) {
      return const SizedBox.shrink();
    }
    void open() =>
        context.go(hasKey ? AppRoutes.goalPlan(goal.id) : AppRoutes.planner);

    if (goal.milestones.isNotEmpty) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: AshuButton.quiet(label: 'Suggest a plan', onPressed: open),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.large),
      child: AshuCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Let AshuOS plan this', style: AppText.cardTitle),
            const SizedBox(height: AppSpacing.micro),
            const Text(
              'Milestones, a routine and your first tasks. You choose what to '
              'keep.',
              style: AppText.secondary,
            ),
            const SizedBox(height: AppSpacing.small),
            AshuButton.secondary(
              label: hasKey ? 'Make a plan' : 'Set it up',
              onPressed: open,
            ),
          ],
        ),
      ),
    );
  }
}
