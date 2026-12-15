import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/moment.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../shared/widgets/tick_row.dart';
import '../../efforts/presentation/effort_providers.dart';
import '../../tasks/domain/duration_text.dart';
import '../domain/habit.dart';
import 'habit_form.dart';
import 'habit_providers.dart';

/// Today's habits, ready to tick. Tapping one opens its system.
class RoutineList extends StatelessWidget {
  const RoutineList(this.habits, {super.key});

  final List<Habit> habits;

  @override
  Widget build(BuildContext context) => AshuCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (i, habit) in habits.indexed) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.borderSubtle),
          _RoutineRow(habit, key: ValueKey(habit.id)),
        ],
      ],
    ),
  );
}

class _RoutineRow extends ConsumerWidget {
  const _RoutineRow(this.habit, {super.key});

  final Habit habit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(momentProvider);
    final done = habit.isDoneOn(now);
    final minutes = habit.minutes;
    final system = ref
        .watch(effortsProvider)
        .value
        ?.where((effort) => effort.id == habit.effortId)
        .firstOrNull;
    final week =
        '${habit.countInWeekOf(now)} of ${habit.weeklyTarget} this week';

    return TickRow(
      title: habit.title,
      done: done,
      details: [
        ?system?.title,
        week,
        if (minutes != null) durationText(minutes),
      ],
      onDone: (done) => saveOrSay(
        context,
        ref.read(habitsProvider.notifier).tick(habit.id, now, done: done),
      ),
      onOpen: () => system == null
          ? editHabit(context, habit)
          : context.go(AppRoutes.effort(system.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                Text(
                  habit.title,
                  style: AppText.label.copyWith(
                    color: done
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                    decoration: done ? TextDecoration.lineThrough : null,
                    decorationColor: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.micro),
                Text(
                  [?system?.title, week].join('. '),
                  style: AppText.metadata,
                ),
                // What to do, right when it is time to do it.
                if (!done)
                  for (final (i, step) in habit.steps.indexed)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.micro),
                      child: Text('${i + 1}. $step', style: AppText.secondary),
                    ),
                if (!done && habit.smallVersion.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.micro),
                    child: Text(
                      'Hard day? ${habit.smallVersion}',
                      style: AppText.secondary,
                    ),
                  ),
              ],
            ),
          ),
          if (minutes != null) ...[
            const SizedBox(width: AppSpacing.small),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(durationText(minutes), style: AppText.metadata),
            ),
          ],
        ],
      ),
    );
  }
}
