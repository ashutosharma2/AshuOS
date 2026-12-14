import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../shared/widgets/life_area_label.dart';
import '../../goals/domain/goal.dart';
import '../../tasks/domain/task.dart';
import '../domain/effort.dart';

/// One project or system in a list. Tapping it opens it.
class EffortCard extends StatelessWidget {
  const EffortCard(this.effort, {required this.tasks, this.goal, super.key});

  final Effort effort;

  /// Its own tasks.
  final List<Task> tasks;

  /// Its goal, unless that is already plain from the page around it.
  final Goal? goal;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.small),
    child: AshuCard(
      padding: const EdgeInsets.all(AppSpacing.standard),
      onTap: () => context.go(AppRoutes.effort(effort.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.small,
            runSpacing: 2,
            children: [
              Text(effort.kind.label, style: AppText.metadata),
              LifeAreaLabel(effort.area),
              if (goal != null) Text(goal!.title, style: AppText.metadata),
            ],
          ),
          const SizedBox(height: AppSpacing.compact),
          Text(effort.title, style: AppText.cardTitle),
          const SizedBox(height: 2),
          Text(effortStatus(context, effort, tasks), style: AppText.secondary),
        ],
      ),
    ),
  );
}

/// Where it stands: when it ended, or its tasks and its date.
String effortStatus(BuildContext context, Effort effort, List<Task> tasks) {
  final dates = MaterialLocalizations.of(context);
  if (effort.endedAt case final ended?) {
    return '${effort.kind.ended} ${dates.formatShortDate(ended)}';
  }
  final note = tasksNote(effort.kind, tasks);
  final target = effort.targetDate;
  return target == null ? note : '$note. By ${dates.formatShortDate(target)}';
}
