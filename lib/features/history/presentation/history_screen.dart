import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/destinations.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/both.dart';
import '../../../core/utils/moment.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_dialogs.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/utils/day_text.dart';
import '../../../shared/widgets/life_area_label.dart';
import '../../efforts/domain/effort.dart';
import '../../efforts/presentation/effort_providers.dart';
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goal_providers.dart';
import '../../habits/domain/habit.dart';
import '../../habits/presentation/habit_providers.dart';
import '../../tasks/domain/task.dart';
import '../../tasks/presentation/task_providers.dart';
import '../domain/done_entry.dart';
import 'history_providers.dart';

/// Everything finished, day by day.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  static const _step = 30;
  int _days = _step;

  @override
  Widget build(BuildContext context) => AshuPage(
    title: 'History',
    subtitle: 'What you finished, day by day. A quiet day is just a quiet day.',
    leading: AshuButton.quiet(
      label: 'Profile',
      icon: Icons.arrow_back,
      onPressed: () => context.go(Destination.profile.path),
    ),
    children: [
      AshuAsync<
        (
          List<DoneEntry>,
          ((List<Task>, List<Goal>), (List<Effort>, List<Habit>)),
        )
      >(
        value: both(
          ref.watch(historyProvider),
          both(
            both(ref.watch(tasksProvider), ref.watch(goalsProvider)),
            both(ref.watch(effortsProvider), ref.watch(habitsProvider)),
          ),
        ),
        what: 'your history',
        onRetry: () {
          reopenDatabase(ref);
          ref
            ..invalidate(tasksProvider)
            ..invalidate(goalsProvider)
            ..invalidate(effortsProvider)
            ..invalidate(habitsProvider)
            ..invalidate(historyProvider);
        },
        isEmpty: (found) => found.$1.isEmpty,
        empty: const AshuEmptyState(
          icon: Icons.history,
          title: 'Nothing finished yet',
          message:
              'Tasks, milestones, projects and goals you finish will show '
              'here.',
        ),
        builder: (found) {
          final (entries, ((tasks, goals), (efforts, habits))) = found;
          final places = placesOf(tasks, goals, efforts, habits);
          final days = byDay(entries);
          final now = ref.watch(momentProvider);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (:day, :entries) in days.take(_days)) ...[
                AshuSectionHeader(title: dayText(context, day, now)),
                _Day([
                  for (final entry in entries)
                    _EntryRow(
                      entry,
                      goal: goals
                          .where((goal) => goal.id == entry.goalId)
                          .firstOrNull,
                      exists: places.contains(entry.key),
                      key: ValueKey(entry.key),
                    ),
                ]),
                const SizedBox(height: AppSpacing.large),
              ],
              if (days.length > _days)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AshuButton.secondary(
                    label: 'Show earlier days',
                    onPressed: () => setState(() => _days += _step),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}

class _Day extends StatelessWidget {
  const _Day(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => AshuCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.borderSubtle),
          row,
        ],
      ],
    ),
  );
}

class _EntryRow extends ConsumerWidget {
  const _EntryRow(
    this.entry, {
    required this.goal,
    required this.exists,
    super.key,
  });

  final DoneEntry entry;
  final Goal? goal;

  /// False when the thing itself has been deleted since.
  final bool exists;

  Future<void> _takeOut(BuildContext context, WidgetRef ref) async {
    final kind = entry.kind.label.toLowerCase();
    final sure = await showAshuConfirm(
      context,
      title: 'Take this out of your history?',
      message: exists
          ? '“${entry.title}” will go back to not done.'
          : 'You deleted this $kind, so “${entry.title}” cannot come back '
                'after this.',
      confirmLabel: 'Take out',
      destructive: !exists,
    );
    if (sure && context.mounted) {
      await saveOrSay(
        context,
        ref.read(historyProvider.notifier).takeOut(entry),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (icon, color) = switch (entry.kind) {
      DoneKind.task => (Icons.check, AppColors.accent),
      DoneKind.milestone => (Icons.signpost_outlined, AppColors.accent),
      DoneKind.project => (Icons.task_alt, AppColors.accent),
      DoneKind.habit => (Icons.repeat, AppColors.accent),
      // Finishing a goal is the rare, big moment gold is kept for.
      DoneKind.goal => (Icons.flag, AppColors.gold),
    };
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.standard,
        AppSpacing.micro,
        AppSpacing.micro,
        AppSpacing.micro,
      ),
      child: Row(
        children: [
          ExcludeSemantics(child: Icon(icon, size: 18, color: color)),
          const SizedBox(width: AppSpacing.standard),
          Expanded(
            child: MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.compact,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.title, style: AppText.label),
                    const SizedBox(height: AppSpacing.micro),
                    Wrap(
                      spacing: AppSpacing.small,
                      runSpacing: 2,
                      children: [
                        Text(entry.kind.label, style: AppText.metadata),
                        if (entry.area != null) LifeAreaLabel(entry.area!),
                        if (goal != null)
                          Text(goal!.title, style: AppText.metadata),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          AshuIconButton(
            icon: Icons.undo,
            label: 'Take out ${entry.title}',
            onPressed: () => _takeOut(context, ref),
          ),
        ],
      ),
    );
  }
}
