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
import '../../../shared/widgets/life_area_label.dart';
import '../domain/habit.dart';
import 'habit_providers.dart';

const _cell = AppSizes.touchTarget;
const _dayColumn = 64.0;
const _header = 150.0;

/// A month on one page: the days down the side, every habit across the top,
/// grouped by area of life. A tap ticks a day.
class HabitGrid extends ConsumerStatefulWidget {
  const HabitGrid(this.habits, {super.key});

  final List<Habit> habits;

  @override
  ConsumerState<HabitGrid> createState() => _HabitGridState();
}

class _HabitGridState extends ConsumerState<HabitGrid> {
  /// Months before this one. Never a month that has not come yet.
  int _back = 0;

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(momentProvider);
    final today = dateOnly(now);
    final month = DateTime(now.year, now.month - _back);
    final days = monthOf(month);
    final habits = byArea(widget.habits);
    final words = MaterialLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AshuIconButton(
              icon: Icons.chevron_left,
              label: 'Month before',
              onPressed: () => setState(() => _back++),
            ),
            Expanded(
              child: Text(
                words.formatMonthYear(month),
                style: AppText.sectionTitle,
                textAlign: TextAlign.center,
              ),
            ),
            AshuIconButton(
              icon: Icons.chevron_right,
              label: 'Month after',
              onPressed: _back == 0 ? null : () => setState(() => _back--),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.compact),
        AshuCard(
          padding: EdgeInsets.zero,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The days stay in place while the habits scroll sideways.
              SizedBox(
                width: _dayColumn,
                child: Column(
                  children: [
                    const SizedBox(height: _header),
                    for (final day in days)
                      _DayLabel(day, isToday: day == today),
                    const _Corner('Done'),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [for (final habit in habits) _Title(habit)],
                      ),
                      for (final day in days)
                        Container(
                          color: day == today
                              ? AppColors.accentBackground
                              : null,
                          child: Row(
                            children: [
                              for (final habit in habits)
                                _Cell(
                                  key: ValueKey('${habit.id}-grid-$day'),
                                  habit: habit,
                                  day: day,
                                  today: today,
                                ),
                            ],
                          ),
                        ),
                      Row(
                        children: [
                          for (final habit in habits)
                            SizedBox.square(
                              dimension: _cell,
                              child: Center(
                                child: Text(
                                  '${countInMonthOf(habit, month)}',
                                  style: AppText.label,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.compact),
        const Text(
          'A large circle is a planned day. Missing one never counts against '
          'you.',
          style: AppText.secondary,
        ),
      ],
    );
  }
}

class _DayLabel extends StatelessWidget {
  const _DayLabel(this.day, {required this.isToday});

  final DateTime day;
  final bool isToday;

  @override
  Widget build(BuildContext context) => Container(
    height: _cell,
    color: isToday ? AppColors.accentBackground : null,
    padding: const EdgeInsetsDirectional.only(start: AppSpacing.small),
    alignment: AlignmentDirectional.centerStart,
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Text(
        '${weekdayNames[day.weekday - 1]} ${day.day}',
        style: AppText.metadata.copyWith(
          color: isToday ? AppColors.accent : AppColors.textSecondary,
        ),
      ),
    ),
  );
}

class _Corner extends StatelessWidget {
  const _Corner(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    height: _cell,
    padding: const EdgeInsetsDirectional.only(start: AppSpacing.small),
    alignment: AlignmentDirectional.centerStart,
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Text(text, style: AppText.label),
    ),
  );
}

/// A habit's name, turned on its side like a column in a notebook, under the
/// icon of its area.
class _Title extends StatelessWidget {
  const _Title(this.habit);

  final Habit habit;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _cell,
    height: _header,
    child: Semantics(
      header: true,
      label: '${habit.title}, ${habit.area.label}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.small),
        child: Column(
          children: [
            Icon(habit.area.icon, size: 16, color: AppColors.textMuted),
            const SizedBox(height: AppSpacing.compact),
            Expanded(
              child: RotatedBox(
                quarterTurns: 3,
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: Text(
                    habit.title,
                    style: AppText.metadata.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Cell extends ConsumerWidget {
  const _Cell({
    required this.habit,
    required this.day,
    required this.today,
    super.key,
  });

  final Habit habit;
  final DateTime day;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = habit.isDoneOn(day);
    final planned = habit.days.contains(day.weekday);
    final later = day.isAfter(today);
    void tap() => saveOrSay(
      context,
      ref.read(habitsProvider.notifier).tick(habit.id, day, done: !done),
    );

    return Semantics(
      container: true,
      button: true,
      enabled: !later,
      checked: done,
      label:
          '${habit.title}, '
          '${MaterialLocalizations.of(context).formatFullDate(day)}'
          '${planned ? ', planned' : ''}',
      onTap: later ? null : tap,
      excludeSemantics: true,
      child: InkWell(
        onTap: later ? null : tap,
        child: SizedBox.square(
          dimension: _cell,
          child: Center(
            child: later
                ? null
                : CheckMark(done: done, size: done || planned ? 20 : 6),
          ),
        ),
      ),
    );
  }
}
