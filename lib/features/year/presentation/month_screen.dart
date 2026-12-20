import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../history/domain/done_entry.dart';
import '../../tasks/presentation/task_list.dart';
import '../domain/month_view.dart';
import 'theme_form.dart';
import 'year_providers.dart';

/// One month: its theme, and the goals, projects and tasks that fall in it.
class MonthScreen extends ConsumerWidget {
  const MonthScreen({required this.monthKey, super.key});

  /// Such as 2027-01.
  final String monthKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = monthFromKey(monthKey);
    final back = AshuButton.quiet(
      label: 'Year at a glance',
      icon: Icons.arrow_back,
      onPressed: () => context.go(AppRoutes.year),
    );
    if (month == null) {
      return AshuPage(
        title: 'Month',
        leading: back,
        children: const [
          AshuEmptyState(
            icon: Icons.calendar_month_outlined,
            title: 'This is not a month',
            message: 'Go back to the year and choose one there.',
          ),
        ],
      );
    }

    final value = ref.watch(yearProvider(month.year));
    final view = value.value?.months[month.month - 1];
    void open(int monthsOn) => context.go(
      AppRoutes.month(DateTime(month.year, month.month + monthsOn)),
    );

    return AshuPage(
      title: MaterialLocalizations.of(context).formatMonthYear(month),
      subtitle: view == null || view.theme.isEmpty ? null : view.theme,
      leading: back,
      actions: [
        if (view != null)
          AshuButton.secondary(
            label: view.theme.isEmpty ? 'Add a theme' : 'Change theme',
            onPressed: () => editTheme(context, view),
          ),
        AshuIconButton(
          icon: Icons.chevron_left,
          label: 'Month before',
          onPressed: () => open(-1),
        ),
        AshuIconButton(
          icon: Icons.chevron_right,
          label: 'Month after',
          onPressed: () => open(1),
        ),
      ],
      children: [
        AshuAsync<YearView>(
          value: value,
          what: 'this month',
          onRetry: () => retryYear(ref),
          builder: (year) => _Month(year.months[month.month - 1]),
        ),
      ],
    );
  }
}

class _Month extends StatelessWidget {
  const _Month(this.view);

  final MonthView view;

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    String on(int day) =>
        dates.formatShortDate(DateTime(view.month.year, view.month.month, day));

    final sections = [
      if (view.goals.isNotEmpty)
        (
          'Goals',
          _Links([
            for (final (:goal, :day, :isFinished) in view.goals)
              (
                title: goal.title,
                note: isFinished
                    ? 'Finished ${on(day)}'
                    : 'By ${on(day)}. ${goal.progressText}',
                path: AppRoutes.goal(goal.id),
              ),
          ]),
        ),
      if (view.projects.isNotEmpty)
        (
          'Projects',
          _Links([
            for (final (:project, from: _, to: _) in view.projects)
              (
                title: project.title,
                note: switch ((project.endedAt, project.targetDate)) {
                  (final ended?, _) =>
                    'Finished ${dates.formatShortDate(ended)}',
                  (null, final target?) =>
                    'By ${dates.formatShortDate(target)}',
                  (null, null) => 'No target date',
                },
                path: AppRoutes.effort(project.id),
              ),
          ]),
        ),
      if (view.planned.isNotEmpty) ('Planned tasks', TaskList(view.planned)),
      if (view.done.isNotEmpty) ('Done', _Done(view)),
    ];
    if (sections.isEmpty) {
      return const AshuEmptyState(
        icon: Icons.calendar_month_outlined,
        title: 'Nothing here yet',
        message:
            'Goals and projects with a date in this month show up here, and '
            'so does everything you finish in it.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, (title, content)) in sections.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.section),
          AshuSectionHeader(title: title),
          content,
        ],
      ],
    );
  }
}

class _Links extends StatelessWidget {
  const _Links(this.links);

  final List<({String title, String note, String path})> links;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.small,
    children: [
      for (final link in links)
        AshuCard(
          padding: const EdgeInsets.all(AppSpacing.standard),
          onTap: () => context.go(link.path),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(link.title, style: AppText.cardTitle),
              Text(link.note, style: AppText.secondary),
            ],
          ),
        ),
    ],
  );
}

/// The large things by name, and how many small ones there were.
class _Done extends StatelessWidget {
  const _Done(this.view);

  final MonthView view;

  @override
  Widget build(BuildContext context) {
    final days = view.doneDays.length;
    final milestones = [
      for (final entry in view.done)
        if (entry.kind == DoneKind.milestone) entry.title,
    ];
    final things = view.done.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.micro,
      children: [
        Text(
          '$things ${things == 1 ? 'thing' : 'things'} on $days '
          '${days == 1 ? 'day' : 'days'}.',
          style: AppText.body,
        ),
        for (final title in milestones)
          Text('Milestone: $title', style: AppText.secondary),
        AshuButton.quiet(
          label: 'See your history',
          onPressed: () => context.go(AppRoutes.history),
        ),
      ],
    );
  }
}
