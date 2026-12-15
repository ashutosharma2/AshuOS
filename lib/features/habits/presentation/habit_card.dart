import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/moment.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../shared/utils/dates.dart';
import '../../../shared/widgets/check_mark.dart';
import '../../tasks/domain/duration_text.dart';
import '../domain/habit.dart';
import 'habit_form.dart';
import 'habit_providers.dart';

/// One habit: its week, when it happens and what to do each time.
class HabitCard extends ConsumerWidget {
  const HabitCard(this.habit, {this.systemTitle, super.key});

  final Habit habit;

  /// Its system, unless that is already plain from the page around it.
  final String? systemTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = dateOnly(ref.watch(momentProvider));
    final count = habit.countInWeekOf(today);
    final minutes = habit.minutes;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.standard),
      child: AshuCard(
        padding: const EdgeInsets.all(AppSpacing.standard),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(habit.title, style: AppText.cardTitle),
                      const SizedBox(height: 2),
                      Text(
                        [
                          habit.daysText,
                          if (minutes != null) durationText(minutes),
                        ].join('. '),
                        style: AppText.secondary,
                      ),
                      if (systemTitle != null)
                        Text('Part of “$systemTitle”', style: AppText.metadata),
                    ],
                  ),
                ),
                AshuIconButton(
                  icon: Icons.edit_outlined,
                  label: 'Edit ${habit.title}',
                  onPressed: () => editHabit(context, habit),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.small),
            Row(
              children: [
                for (final day in weekOf(today))
                  Expanded(
                    child: _DayButton(
                      key: ValueKey('${habit.id}-${day.weekday}'),
                      day: day,
                      habit: habit,
                      isToday: day == today,
                      // A day that has not happened yet cannot be done.
                      onTap: day.isAfter(today)
                          ? null
                          : () => saveOrSay(
                              context,
                              ref
                                  .read(habitsProvider.notifier)
                                  .tick(
                                    habit.id,
                                    day,
                                    done: !habit.isDoneOn(day),
                                  ),
                            ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.compact),
            Text(
              habit.targetMetInWeekOf(today)
                  ? '$count this week. That’s your target of '
                        '${habit.weeklyTarget}.'
                  : '$count of ${habit.weeklyTarget} this week',
              style: AppText.secondary,
            ),
            if (habit.steps.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.standard),
              const Text('Each time', style: AppText.label),
              for (final (i, step) in habit.steps.indexed)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.micro),
                  child: Text('${i + 1}. $step', style: AppText.body),
                ),
            ],
            if (habit.smallVersion.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.standard),
              const Text('On a hard day', style: AppText.label),
              const SizedBox(height: AppSpacing.micro),
              Text(habit.smallVersion, style: AppText.body),
            ],
          ],
        ),
      ),
    );
  }
}

/// One day of the week. Planned days have a large mark, the others a small one.
class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.day,
    required this.habit,
    required this.isToday,
    required this.onTap,
    super.key,
  });

  final DateTime day;
  final Habit habit;
  final bool isToday;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final words = MaterialLocalizations.of(context);
    final done = habit.isDoneOn(day);
    final planned = habit.days.contains(day.weekday);
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      checked: done,
      label:
          '${habit.title}, ${words.formatFullDate(day)}'
          '${planned ? ', planned' : ''}',
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: AppRadii.button,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Opacity(
            opacity: onTap == null ? 0.6 : 1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: Text(
                    // narrowWeekdays starts on Sunday.
                    words.narrowWeekdays[day.weekday % 7],
                    style: AppText.metadata.copyWith(
                      color: isToday
                          ? AppColors.accent
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.micro),
                SizedBox.square(
                  dimension: 24,
                  child: Center(
                    child: CheckMark(
                      done: done,
                      size: planned || done ? 24 : 8,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
