import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'ashu_button.dart';

/// A day to choose or leave out, with its label above it.
class AshuDateField extends StatelessWidget {
  const AshuDateField({
    required this.label,
    required this.value,
    required this.today,
    required this.onChanged,
    this.emptyText = 'No date',
    this.canClear = true,
    this.error,
    super.key,
  });

  final String label;
  final DateTime? value;
  final DateTime today;
  final ValueChanged<DateTime?> onChanged;
  final String emptyText;

  /// Whether the day can be left out.
  final bool canClear;

  /// Says what is wrong and how to fix it.
  final String? error;

  Future<void> _choose(BuildContext context) async {
    final chosen = await showDatePicker(
      context: context,
      initialDate: value ?? today,
      currentDate: today,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (chosen != null) onChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final text = value == null
        ? emptyText
        : MaterialLocalizations.of(context).formatShortDate(value!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: Text(label, style: AppText.label)),
        const SizedBox(height: AppSpacing.compact),
        Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label: '$label, $text',
                excludeSemantics: true,
                onTap: () => _choose(context),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surfaceSecondary,
                    side: const BorderSide(color: AppColors.borderStrong),
                    padding: const EdgeInsets.all(AppSpacing.small),
                    alignment: AlignmentDirectional.centerStart,
                  ),
                  onPressed: () => _choose(context),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.compact),
                      Expanded(
                        child: Text(
                          text,
                          style: AppText.body.copyWith(
                            color: value == null
                                ? AppColors.textMuted
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (value != null && canClear)
              AshuIconButton(
                icon: Icons.close,
                label: 'Clear $label',
                onPressed: () => onChanged(null),
              ),
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: AppSpacing.micro),
          Text(
            error!,
            style: AppText.metadata.copyWith(color: AppColors.danger),
          ),
        ],
      ],
    );
  }
}
