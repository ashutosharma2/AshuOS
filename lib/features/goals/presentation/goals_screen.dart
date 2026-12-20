import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_chip.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_progress_bar.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/widgets/life_area_label.dart';
import '../../efforts/domain/effort.dart';
import '../../efforts/presentation/effort_form.dart';
import '../../efforts/presentation/effort_list.dart';
import '../../planner/presentation/planner_providers.dart';
import '../domain/goal.dart';
import 'goal_form.dart';
import 'goal_providers.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  /// Projects or systems, or null for the goals themselves.
  EffortKind? _kind;

  Future<void> _add() async {
    final kind = _kind;
    final id = kind == null
        ? await addGoal(context)
        : await addEffort(context, kind);
    if (id == null || !mounted) return;
    // With a key saved, a new goal gets its plan by itself.
    final plans =
        kind == null &&
        ref.read(keyVaultProvider).isSupported &&
        (ref.read(hasKeyProvider).value ?? false);
    context.go(
      plans
          ? AppRoutes.goalPlan(id)
          : kind == null
          ? AppRoutes.goal(id)
          : AppRoutes.effort(id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kind = _kind;
    // Read when a goal is added, so it has to be ready by then.
    ref.watch(hasKeyProvider);
    return AshuPage(
      title: 'Goals',
      subtitle: 'Where you want to go, and the steps that get you there.',
      actions: [
        AshuButton.primary(
          label: 'Add ${kind?.label.toLowerCase() ?? 'goal'}',
          icon: Icons.add,
          onPressed: _add,
        ),
        AshuButton.secondary(
          label: 'Vision board',
          onPressed: () => context.go(AppRoutes.vision),
        ),
        AshuButton.secondary(
          label: 'Year',
          onPressed: () => context.go(AppRoutes.year),
        ),
      ],
      children: [
        Wrap(
          spacing: AppSpacing.compact,
          runSpacing: AppSpacing.compact,
          children: [
            for (final (option, label) in [
              (null, 'Goals'),
              for (final kind in EffortKind.values) (kind, kind.plural),
            ])
              AshuChip(
                key: ValueKey('show-$label'),
                label: label,
                selected: kind == option,
                onSelected: (_) => setState(() => _kind = option),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.large),
        if (kind == null) const _GoalList() else EffortList(kind),
      ],
    );
  }
}

class _GoalList extends ConsumerWidget {
  const _GoalList();

  @override
  Widget build(BuildContext context, WidgetRef ref) => AshuAsync<List<Goal>>(
    value: ref.watch(goalsProvider),
    what: 'your goals',
    onRetry: () {
      reopenDatabase(ref);
      ref.invalidate(goalsProvider);
    },
    isEmpty: (goals) => goals.isEmpty,
    empty: const AshuEmptyState(
      icon: Icons.flag_outlined,
      title: 'No goals yet',
      message:
          'A goal turns a direction you care about into something you can '
          'finish.',
    ),
    builder: (goals) {
      final open = goals.where((goal) => !goal.isDone).toList();
      final finished = goals.where((goal) => goal.isDone).toList()
        ..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final goal in open) _GoalCard(goal),
          if (finished.isNotEmpty) ...[
            if (open.isNotEmpty) const SizedBox(height: AppSpacing.standard),
            const AshuSectionHeader(title: 'Finished'),
            for (final goal in finished) _GoalCard(goal),
          ],
        ],
      );
    },
  );
}

class _GoalCard extends StatelessWidget {
  const _GoalCard(this.goal);

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final done = goal.completedAt;
    final note = done != null
        ? 'Finished ${MaterialLocalizations.of(context).formatShortDate(done)}'
        : goal.next == null
        ? goal.progressText
        : '${goal.progressText}. Next: ${goal.next!.title}';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.standard),
      child: AshuCard(
        onTap: () => context.go(AppRoutes.goal(goal.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LifeAreaLabel(goal.area),
            const SizedBox(height: AppSpacing.compact),
            Text(goal.title, style: AppText.sectionTitle),
            if (goal.why.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(goal.why, style: AppText.secondary),
            ],
            const SizedBox(height: AppSpacing.standard),
            if (goal.milestones.isNotEmpty && done == null) ...[
              AshuProgressBar(
                value: goal.progress,
                label: goal.title,
                showPercent: false,
              ),
              const SizedBox(height: AppSpacing.compact),
            ],
            Text(note, style: AppText.secondary),
          ],
        ),
      ),
    );
  }
}
