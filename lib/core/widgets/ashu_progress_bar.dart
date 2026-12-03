import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// How far along something is, from 0 to 1. Values outside that are clamped.
class AshuProgressBar extends StatelessWidget {
  const AshuProgressBar({
    required this.value,
    required this.label,
    this.showPercent = true,
    super.key,
  });

  final double value;

  /// What is being measured. Read aloud with the percentage.
  final String label;
  final bool showPercent;

  @override
  Widget build(BuildContext context) {
    final safe = value.isFinite ? value.clamp(0.0, 1.0) : 0.0;
    final percent = '${(safe * 100).round()}%';

    return Semantics(
      label: label,
      value: percent,
      child: ExcludeSemantics(
        child: Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: AppRadii.pill,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: safe),
                  duration: AppMotion.of(context, AppMotion.expand),
                  curve: AppMotion.curve,
                  builder: (context, shown, _) => LinearProgressIndicator(
                    value: shown,
                    minHeight: 6,
                    color: AppColors.accent,
                    backgroundColor: AppColors.surfaceHover,
                  ),
                ),
              ),
            ),
            if (showPercent) ...[
              const SizedBox(width: AppSpacing.small),
              Text(
                percent,
                style: AppText.metadata.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
