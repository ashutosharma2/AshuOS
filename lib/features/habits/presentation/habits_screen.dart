import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/utils/dates.dart';
import '../../../shared/widgets/check_mark.dart';
import '../../../shared/widgets/life_area_label.dart';
import '../../../shared/widgets/sample_notice.dart';
import '../domain/habit.dart';
import 'habit_providers.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = dateOnly(ref.watch(clockProvider)());
    return AshuPage(
      title: 'Habits',
      subtitle: 'The things you do again and again.',
      children: [
        AshuAsync<List<Habit>>(
          value: ref.watch(habitsProvider),
          what: 'your habits',
          onRetry: () => ref.invalidate(habitsProvider),
          isEmpty: (habits) => habits.isEmpty,
          empty: const AshuEmptyState(
            icon: Icons.repeat,
            title: 'No habits yet',
            message:
                'Habits such as reading or swimming will show here with their '
                'history. A missed day never counts against you.',
          ),
          builder: (habits) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SampleNotice(),
              for (final habit in habits)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.standard),
                  child: _HabitCard(
                    habit: habit,
                    today: today,
                    onToggle: (day) =>
                        ref.read(habitsProvider.notifier).toggle(habit.id, day),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.habit,
    required this.today,
    required this.onToggle,
  });

  final Habit habit;
  final DateTime today;
  final ValueChanged<DateTime> onToggle;

  @override
  Widget build(BuildContext context) {
    final count = habit.countInWeekOf(today);
    return AshuCard(
      padding: const EdgeInsets.all(AppSpacing.standard),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LifeAreaLabel(habit.area),
          const SizedBox(height: AppSpacing.micro),
          Text(habit.title, style: AppText.cardTitle),
          const SizedBox(height: 2),
          Text(
            habit.targetMetInWeekOf(today)
                ? '$count this week. That’s your target of '
                      '${habit.weeklyTarget}.'
                : '$count of ${habit.weeklyTarget} this week',
            style: AppText.secondary,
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
                    onTap: day.isAfter(today) ? null : () => onToggle(day),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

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
    // narrowWeekdays starts on Sunday.
    final letter = words.narrowWeekdays[day.weekday % 7];
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      checked: habit.isDoneOn(day),
      label: '${habit.title}, ${words.formatFullDate(day)}',
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: AppRadii.button,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Opacity(
            opacity: onTap == null ? 0.45 : 1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: Text(
                    letter,
                    style: AppText.metadata.copyWith(
                      color: isToday
                          ? AppColors.accent
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.micro),
                CheckMark(done: habit.isDoneOn(day)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
