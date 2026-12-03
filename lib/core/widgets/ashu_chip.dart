import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// A filter that can be switched on and off.
class AshuChip extends StatelessWidget {
  const AshuChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Material(
            color: selected
                ? AppColors.accentBackground
                : AppColors.surfaceSecondary,
            shape: StadiumBorder(
              side: BorderSide(
                color: selected ? AppColors.accentMuted : AppColors.border,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onSelected == null ? null : () => onSelected!(!selected),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.standard,
                  vertical: AppSpacing.small,
                ),
                child: Text(
                  label,
                  style: AppText.label.copyWith(
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
