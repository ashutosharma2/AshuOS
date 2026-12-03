import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'ashu_button.dart';

/// Shown when there is nothing here yet.
class AshuEmptyState extends StatelessWidget {
  const AshuEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => _StateBody(
    icon: icon,
    iconColor: AppColors.accent,
    iconBackground: AppColors.accentBackground,
    title: title,
    message: message,
    action: action,
  );
}

/// Shown when something went wrong. [message] says how to fix it.
class AshuErrorState extends StatelessWidget {
  const AshuErrorState({
    required this.title,
    required this.message,
    this.retryLabel = 'Try again',
    this.onRetry,
    super.key,
  });

  final String title;
  final String message;
  final String retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => _StateBody(
    icon: Icons.error_outline,
    iconColor: AppColors.danger,
    iconBackground: AppColors.surfaceElevated,
    title: title,
    message: message,
    action: onRetry == null
        ? null
        : AshuButton.secondary(label: retryLabel, onPressed: onRetry),
  );
}

/// Shown while content is on its way.
class AshuLoadingState extends StatelessWidget {
  const AshuLoadingState({this.label = 'Loading', super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.major),
        child: Semantics(
          label: label,
          liveRegion: true,
          child: const SizedBox.square(
            dimension: 28,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      ),
    );
  }
}

class _StateBody extends StatelessWidget {
  const _StateBody({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxReading),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Container(
                width: AppSizes.touchTarget,
                height: AppSizes.touchTarget,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: AppRadii.card,
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
            ),
            const SizedBox(height: AppSpacing.standard),
            Text(title, style: AppText.sectionTitle),
            const SizedBox(height: AppSpacing.micro),
            Text(
              message,
              style: AppText.body.copyWith(color: AppColors.textSecondary),
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.cardPadding),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
