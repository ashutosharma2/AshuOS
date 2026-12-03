import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// A list to choose one thing from, with its label above it.
class AshuDropdown<T> extends StatelessWidget {
  const AshuDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.hint,
    this.error,
    super.key,
  });

  final String label;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  final String? hint;

  /// Says what is wrong and how to fix it.
  final String? error;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      ExcludeSemantics(child: Text(label, style: AppText.label)),
      const SizedBox(height: AppSpacing.compact),
      Semantics(
        label: label,
        child: DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          itemHeight: null,
          dropdownColor: AppColors.surfaceElevated,
          iconEnabledColor: AppColors.textSecondary,
          style: AppText.body,
          hint: hint == null
              ? null
              : Text(
                  hint!,
                  style: AppText.body.copyWith(color: AppColors.textMuted),
                ),
          decoration: InputDecoration(errorText: error),
          items: [
            for (final (option, text) in options)
              DropdownMenuItem(
                value: option,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSizes.touchTarget,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    heightFactor: 1,
                    child: Text(text),
                  ),
                ),
              ),
          ],
          selectedItemBuilder: (_) => [
            for (final (_, text) in options)
              Text(text, overflow: TextOverflow.ellipsis),
          ],
          onChanged: (chosen) => onChanged(chosen as T),
        ),
      ),
    ],
  );
}
