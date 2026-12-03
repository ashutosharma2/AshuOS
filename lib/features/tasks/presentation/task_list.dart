import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../shared/utils/dates.dart';
import '../../../shared/utils/day_text.dart';
import '../../../shared/widgets/life_area_label.dart';
import '../../../shared/widgets/tick_row.dart';
import '../../goals/presentation/goal_providers.dart';
import '../domain/duration_text.dart';
import '../domain/task.dart';
import 'task_form.dart';
import 'task_providers.dart';

/// Tasks that can be ticked and opened.
class TaskList extends ConsumerWidget {
  const TaskList(this.tasks, {this.insideGoal = false, super.key});

  final List<Task> tasks;

  /// Whether the goal is already plain from the page around the list.
  final bool insideGoal;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AshuCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (i, task) in tasks.indexed) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.borderSubtle),
          _TaskRow(task, insideGoal: insideGoal, key: ValueKey(task.id)),
        ],
      ],
    ),
  );
}

class _TaskRow extends ConsumerWidget {
  const _TaskRow(this.task, {required this.insideGoal, super.key});

  final Task task;
  final bool insideGoal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final goal = ref
        .watch(goalsProvider)
        .value
        ?.where((g) => g.id == task.goalId)
        .firstOrNull;
    final link = insideGoal
        ? goal?.milestone(task.milestoneId)?.title
        : goal?.title;
    final day = _dayNote(context, now);
    final minutes = task.minutes;

    return TickRow(
      title: task.title,
      done: task.isDone,
      details: [
        ?task.area?.label,
        ?link,
        ?day,
        if (minutes != null) durationText(minutes),
      ],
      onDone: (done) => saveOrSay(
        context,
        ref.read(tasksProvider.notifier).setDone(task.id, done: done),
      ),
      onOpen: () => editTask(context, task),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                Text(
                  task.title,
                  style: AppText.label.copyWith(
                    color: task.isDone
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                    decoration: task.isDone ? TextDecoration.lineThrough : null,
                    decorationColor: AppColors.textSecondary,
                  ),
                ),
                if (task.area != null || link != null || day != null) ...[
                  const SizedBox(height: AppSpacing.micro),
                  Wrap(
                    spacing: AppSpacing.small,
                    runSpacing: 2,
                    children: [
                      if (task.area != null) LifeAreaLabel(task.area!),
                      if (link != null) Text(link, style: AppText.metadata),
                      if (day != null) Text(day, style: AppText.metadata),
                    ],
                  ),
                ],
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

  /// When it was finished or is planned for. A task for today says nothing.
  String? _dayNote(BuildContext context, DateTime now) {
    final done = task.completedAt;
    if (done != null) {
      return task.isDoneOn(now) ? null : 'Done ${_day(context, done, now)}';
    }
    final day = task.day;
    if (day == null || day == dateOnly(now)) return null;
    return day.isBefore(now)
        ? 'Planned for ${_day(context, day, now)}'
        : dayText(context, day, now);
  }

  String _day(BuildContext context, DateTime day, DateTime now) {
    final text = dayText(context, day, now);
    return text == 'Yesterday' ? 'yesterday' : text;
  }
}
