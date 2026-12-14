import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/storage/app_database.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/both.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goal_providers.dart';
import '../../tasks/domain/task.dart';
import '../../tasks/domain/task_lists.dart';
import '../../tasks/presentation/task_providers.dart';
import '../domain/effort.dart';
import 'effort_card.dart';
import 'effort_providers.dart';

/// Every project, or every system: the open ones, then the ended ones.
class EffortList extends ConsumerWidget {
  const EffortList(this.kind, {super.key});

  final EffortKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plural = kind.plural.toLowerCase();
    return AshuAsync<((List<Effort>, List<Task>), List<Goal>)>(
      value: both(
        both(ref.watch(effortsProvider), ref.watch(tasksProvider)),
        ref.watch(goalsProvider),
      ),
      what: 'your $plural',
      onRetry: () {
        reopenDatabase(ref);
        ref
          ..invalidate(effortsProvider)
          ..invalidate(tasksProvider)
          ..invalidate(goalsProvider);
      },
      isEmpty: (found) => !found.$1.$1.any((effort) => effort.kind == kind),
      empty: switch (kind) {
        EffortKind.project => const AshuEmptyState(
          icon: Icons.task_alt,
          title: 'No projects yet',
          message:
              'A project has an end, such as building a website or writing a '
              'paper.',
        ),
        EffortKind.system => const AshuEmptyState(
          icon: Icons.autorenew,
          title: 'No systems yet',
          message:
              'A system keeps going, such as gym training or reading. It has '
              'no finish line.',
        ),
      },
      builder: (found) {
        final ((efforts, tasks), goals) = found;
        Widget card(Effort effort) => EffortCard(
          effort,
          tasks: tasksOfEffort(tasks, effort.id),
          goal: goals.where((g) => g.id == effort.goalId).firstOrNull,
        );
        final own = efforts.where((effort) => effort.kind == kind);
        final open = own.where((effort) => effort.isOpen).toList();
        final ended = own.where((effort) => !effort.isOpen).toList()
          ..sort((a, b) => b.endedAt!.compareTo(a.endedAt!));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final effort in open) card(effort),
            if (ended.isNotEmpty) ...[
              if (open.isNotEmpty) const SizedBox(height: AppSpacing.standard),
              AshuSectionHeader(title: kind.ended),
              for (final effort in ended) card(effort),
            ],
          ],
        );
      },
    );
  }
}
