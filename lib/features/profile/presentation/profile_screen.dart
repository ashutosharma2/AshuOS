import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => AshuPage(
    title: 'Profile',
    subtitle: 'How you are developing over time.',
    children: [
      const AshuEmptyState(
        icon: Icons.insights_outlined,
        title: 'No activity yet',
        message:
            'Your stats and your year of activity will build up here from '
            'what you actually do.',
      ),
      const SizedBox(height: AppSpacing.major),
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
