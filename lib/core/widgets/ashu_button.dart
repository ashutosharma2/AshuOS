import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum _Kind { primary, secondary, quiet }

/// A button. Use one primary button per view at most.
class AshuButton extends StatelessWidget {
  const AshuButton.primary({
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    super.key,
  }) : _kind = _Kind.primary;

  const AshuButton.secondary({
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    super.key,
  }) : _kind = _Kind.secondary;

  const AshuButton.quiet({
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    super.key,
  }) : _kind = _Kind.quiet;

  final String label;
  final IconData? icon;

  /// Null turns the button off.
  final VoidCallback? onPressed;

  /// Shows a spinner and ignores presses while work is under way.
  final bool busy;

  final _Kind _kind;

  @override
  Widget build(BuildContext context) {
    final action = busy ? null : onPressed;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (busy)
          const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.textMuted,
            ),
          )
        else if (icon != null)
          Icon(icon, size: 18),
        if (busy || icon != null) const SizedBox(width: AppSpacing.compact),
        Flexible(child: Text(label)),
      ],
    );

    return switch (_kind) {
      _Kind.primary => FilledButton(onPressed: action, child: child),
      _Kind.secondary => OutlinedButton(onPressed: action, child: child),
      _Kind.quiet => TextButton(onPressed: action, child: child),
    };
  }
}

/// A button that is only an icon. [label] is read aloud and shown on hover.
class AshuIconButton extends StatelessWidget {
  const AshuIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon),
      tooltip: label,
      onPressed: onPressed,
      color: AppColors.textSecondary,
      disabledColor: AppColors.textMuted,
      constraints: const BoxConstraints(
        minWidth: AppSizes.touchTarget,
        minHeight: AppSizes.touchTarget,
      ),
    );
  }
}
