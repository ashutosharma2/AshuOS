import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_progress_bar.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/widgets/life_area_label.dart';
import '../../../shared/widgets/sample_notice.dart';
import '../domain/character_stat.dart';
import 'stat_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AshuPage(
    title: 'Profile',
    subtitle: 'How you are developing over time.',
    children: [
      _Row(
        icon: Icons.history,
        title: 'History',
        message: 'What you have finished, day by day.',
        onTap: () => context.go(AppRoutes.history),
      ),
      const SizedBox(height: AppSpacing.small),
      _Row(
        icon: Icons.alarm,
        title: 'Morning notification',
        message: 'What to do, as soon as you wake up.',
        onTap: () => context.go(AppRoutes.wakeUp),
      ),
      const SizedBox(height: AppSpacing.small),
      _Row(
        icon: Icons.auto_awesome_outlined,
        title: 'Goal plans',
        message: 'Let AshuOS turn your goals into steps.',
        onTap: () => context.go(AppRoutes.planner),
      ),
      const SizedBox(height: AppSpacing.section),
      AshuAsync<List<CharacterStat>>(
        value: ref.watch(statsProvider),
        what: 'your stats',
        onRetry: () => ref.invalidate(statsProvider),
        isEmpty: (stats) => stats.isEmpty,
        empty: const AshuEmptyState(
          icon: Icons.insights_outlined,
          title: 'No activity yet',
          message: 'Your stats will build up here from what you actually do.',
        ),
        builder: _Stats.new,
      ),
      const SizedBox(height: AppSpacing.section),
      const AshuSectionHeader(title: 'About this app'),
      _Row(
        icon: Icons.palette_outlined,
        title: 'Design system',
        message: 'The colours, text styles and parts AshuOS is made from.',
        onTap: () => context.go(AppRoutes.designGallery),
      ),
      const SizedBox(height: AppSpacing.small),
      _Row(
        icon: Icons.description_outlined,
        title: 'Licences',
        message: 'The open-source work AshuOS uses.',
        onTap: () =>
            showLicensePage(context: context, applicationName: 'AshuOS'),
      ),
    ],
  );
}

class _Stats extends StatelessWidget {
  const _Stats(this.stats);

  final List<CharacterStat> stats;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SampleNotice(),
      for (final priority in StatPriority.values)
        if (statsWith(priority, stats) case final group when group.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.large),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AshuSectionHeader(title: priority.label),
                LayoutBuilder(
                  builder: (context, box) {
                    final columns = box.maxWidth >= 640 ? 2 : 1;
                    const gap = AppSpacing.standard;
                    final width =
                        (box.maxWidth - gap * (columns - 1)) / columns;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final stat in group)
                          SizedBox(width: width, child: _StatCard(stat)),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
    ],
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard(this.stat);

  final CharacterStat stat;

  @override
  Widget build(BuildContext context) => AshuCard(
    padding: const EdgeInsets.all(AppSpacing.standard),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(stat.area.icon, color: AppColors.accent),
            const SizedBox(width: AppSpacing.small),
            Expanded(child: Text(stat.area.label, style: AppText.cardTitle)),
            const SizedBox(width: AppSpacing.small),
            Text(
              'Level ${stat.level}',
              style: AppText.label.copyWith(fontFeatures: AppText.tabular),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.small),
        AshuProgressBar(
          value: stat.progress,
          label: '${stat.area.label}, towards level ${stat.level + 1}',
        ),
        const SizedBox(height: AppSpacing.compact),
        Text('${stat.weight}% of your attention', style: AppText.metadata),
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.message,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AshuCard(
    onTap: onTap,
    padding: const EdgeInsets.all(AppSpacing.standard),
    child: Row(
      children: [
        Icon(icon, color: AppColors.textSecondary),
        const SizedBox(width: AppSpacing.standard),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.cardTitle),
              Text(message, style: AppText.secondary),
            ],
          ),
        ),
        const Icon(Icons.chevron_right, color: AppColors.textMuted),
      ],
    ),
  );
}
