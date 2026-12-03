import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/destinations.dart';
import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/widgets/sample_notice.dart';
import '../../memories/domain/memory.dart';
import '../../memories/presentation/memory_providers.dart';
import '../domain/day.dart';
import '../domain/duration_text.dart';
import '../domain/greeting.dart';
import 'day_providers.dart';
import 'task_row.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    return AshuPage(
      title: greetingFor(now),
      subtitle: MaterialLocalizations.of(context).formatFullDate(now),
      children: [
        AshuAsync<DayPlan>(
          value: ref.watch(todayProvider),
          what: 'today',
          onRetry: () => ref.invalidate(todayProvider),
          isEmpty: (plan) => plan.isEmpty,
          empty: AshuEmptyState(
            icon: Icons.wb_sunny_outlined,
            title: 'Nothing planned for today',
            message:
                'Your focus, tasks and schedule will show here once you have '
                'a goal to work towards.',
            action: AshuButton.secondary(
              label: 'Go to goals',
              onPressed: () => context.go(Destination.goals.path),
            ),
          ),
          builder: (plan) => _Today(plan),
        ),
      ],
    );
  }
}

class _Today extends StatelessWidget {
  const _Today(this.plan);

  final DayPlan plan;

  @override
  Widget build(BuildContext context) {
    final wide =
        AppBreakpoints.forWidth(MediaQuery.sizeOf(context).width) ==
        ScreenSize.desktop;
    final side = [
      if (plan.schedule.isNotEmpty) _Schedule(plan.schedule),
      const _RecentMemories(),
    ];
    const gap = SizedBox(height: AppSpacing.section);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SampleNotice(),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _Work(plan)),
              const SizedBox(width: AppSpacing.section),
              SizedBox(
                width: AppSizes.sidePanel,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, part) in side.indexed) ...[
                      if (i > 0) gap,
                      part,
                    ],
                  ],
                ),
              ),
            ],
          )
        else ...[
          _Work(plan),
          for (final part in side) ...[gap, part],
        ],
      ],
    );
  }
}

class _Work extends ConsumerWidget {
  const _Work(this.plan);

  final DayPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toggle = ref.read(todayProvider.notifier).toggle;
    final left = plan.minutesLeft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Focus(plan.focus),
        const SizedBox(height: AppSpacing.section),
        if (plan.priorities.isNotEmpty) ...[
          const AshuSectionHeader(title: 'Do these first'),
          _TaskList(tasks: plan.priorities, onToggle: toggle),
          const SizedBox(height: AppSpacing.section),
        ],
        if (plan.others.isNotEmpty) ...[
          const AshuSectionHeader(title: 'Also today'),
          _TaskList(tasks: plan.others, onToggle: toggle),
          const SizedBox(height: AppSpacing.small),
        ],
        if (plan.tasks.isNotEmpty)
          Text(
            left == 0
                ? 'All ${plan.tasks.length} done.'
                : '${plan.doneCount} of ${plan.tasks.length} done. '
                      'About ${durationText(left)} left.',
            style: AppText.secondary,
          ),
      ],
    );
  }
}

class _Focus extends StatelessWidget {
  const _Focus(this.focus);

  final String focus;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.large),
    decoration: const BoxDecoration(
      color: AppColors.accentBackground,
      borderRadius: AppRadii.hero,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Today’s focus',
          style: AppText.secondary.copyWith(color: AppColors.accent),
        ),
        const SizedBox(height: AppSpacing.micro),
        Text(focus, style: AppText.pageTitle.copyWith(fontSize: 22)),
      ],
    ),
  );
}

class _TaskList extends StatelessWidget {
  const _TaskList({required this.tasks, required this.onToggle});

  final List<DayTask> tasks;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) => AshuCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (i, task) in tasks.indexed) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.borderSubtle),
          TaskRow(task: task, onToggle: () => onToggle(task.id)),
        ],
      ],
    ),
  );
}

class _Schedule extends StatelessWidget {
  const _Schedule(this.blocks);

  final List<ScheduleBlock> blocks;

  @override
  Widget build(BuildContext context) {
    String time(DateTime value) =>
        MaterialLocalizations.of(context)
            .formatTimeOfDay(TimeOfDay.fromDateTime(value));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AshuSectionHeader(title: 'Schedule'),
        for (final block in blocks)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.small),
            child: Container(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.small,
              ),
              decoration: const BoxDecoration(
                border: BorderDirectional(
                  start: BorderSide(color: AppColors.accentMuted, width: 3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(block.title, style: AppText.label),
                  Text(
                    '${time(block.start)} to ${time(block.end)}',
                    style: AppText.metadata,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _RecentMemories extends ConsumerWidget {
  const _RecentMemories();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memories = findMemories(
      ref.watch(memoriesProvider).value ?? const [],
    );
    if (memories.isEmpty) return const SizedBox.shrink();
    final dates = MaterialLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AshuSectionHeader(title: 'Recent memories'),
        for (final memory in memories.take(2))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.small),
            child: AshuCard(
              padding: const EdgeInsets.all(AppSpacing.standard),
              onTap: () => context.go(Destination.memories.path),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(memory.title, style: AppText.cardTitle),
                  const SizedBox(height: 2),
                  Text(
                    dates.formatShortDate(memory.date),
                    style: AppText.metadata,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
