import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/check_mark.dart';
import '../../../shared/widgets/life_area_label.dart';
import '../domain/day.dart';
import '../domain/duration_text.dart';

/// One task. Tapping anywhere on the row ticks it.
class TaskRow extends StatelessWidget {
  const TaskRow({required this.task, required this.onToggle, super.key});

  final DayTask task;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    checked: task.isDone,
    label:
        '${task.title}, ${task.area.label}, '
        '${durationText(task.minutes)}',
    onTap: onToggle,
    excludeSemantics: true,
    child: InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.standard,
          vertical: AppSpacing.small,
        ),
        child: Row(
          children: [
            CheckMark(done: task.isDone),
            const SizedBox(width: AppSpacing.standard),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: AppText.label.copyWith(
                      color: task.isDone
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                      decoration: task.isDone
                          ? TextDecoration.lineThrough
                          : null,
                      decorationColor: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  LifeAreaLabel(task.area),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.small),
            Text(durationText(task.minutes), style: AppText.metadata),
          ],
        ),
      ),
    ),
  );
}
