import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/moment.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../shared/utils/dates.dart';
import '../../tasks/domain/duration_text.dart';
import '../../tasks/presentation/task_form.dart';
import '../../tasks/presentation/task_providers.dart';
import '../domain/day_plan.dart';
import 'plan_providers.dart';

/// What could be done today, why, and a choice about each one.
class SuggestionList extends StatelessWidget {
  const SuggestionList(this.suggestions, {super.key});

  final List<Suggestion> suggestions;

  @override
  Widget build(BuildContext context) => AshuCard(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, suggestion) in suggestions.indexed) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.borderSubtle),
          _SuggestionRow(suggestion, key: ValueKey(suggestion.key)),
        ],
      ],
    ),
  );
}

class _SuggestionRow extends ConsumerWidget {
  const _SuggestionRow(this.suggestion, {super.key});

  final Suggestion suggestion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = dateOnly(ref.watch(momentProvider));
    final minutes = switch (suggestion) {
      TaskSuggestion(:final task) => task.minutes,
      StepSuggestion() => null,
    };

    void open() => switch (suggestion) {
      TaskSuggestion(:final task) => editTask(context, task),
      StepSuggestion(:final goal) => context.go(AppRoutes.goal(goal.id)),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          container: true,
          button: true,
          label: [
            'Open ${suggestion.title}.',
            suggestion.reason,
            if (minutes != null) durationText(minutes),
          ].join(' '),
          onTap: open,
          excludeSemantics: true,
          child: InkWell(
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.standard,
                AppSpacing.standard,
                AppSpacing.standard,
                AppSpacing.micro,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(suggestion.title, style: AppText.label),
                        const SizedBox(height: AppSpacing.micro),
                        Text(suggestion.reason, style: AppText.secondary),
                      ],
                    ),
                  ),
                  if (minutes != null) ...[
                    const SizedBox(width: AppSpacing.small),
                    Text(durationText(minutes), style: AppText.metadata),
                  ],
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.standard,
            AppSpacing.micro,
            AppSpacing.standard,
            AppSpacing.small,
          ),
          child: Wrap(
            spacing: AppSpacing.compact,
            children: [
              switch (suggestion) {
                TaskSuggestion(:final task) => AshuButton.secondary(
                  label: 'Add to today',
                  onPressed: () => saveOrSay(
                    context,
                    ref.read(tasksProvider.notifier).planFor(task.id, today),
                  ),
                ),
                StepSuggestion(:final goal) => AshuButton.secondary(
                  label: 'Add a first step',
                  onPressed: () => addTask(context, goal: goal, day: today),
                ),
              },
              AshuButton.quiet(
                label: 'Not today',
                onPressed: () => saveOrSay(
                  context,
                  ref.read(skipsProvider.notifier).skip(suggestion),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
