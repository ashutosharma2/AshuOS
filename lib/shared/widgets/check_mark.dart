import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// The round mark that shows whether something is done.
class CheckMark extends StatelessWidget {
  const CheckMark({required this.done, this.size = 24, super.key});

  final bool done;
  final double size;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: AppMotion.of(context, AppMotion.quick),
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: done ? AppColors.accent : Colors.transparent,
      border: Border.all(
        color: done ? AppColors.accent : AppColors.borderStrong,
        width: 1.5,
      ),
    ),
    child: done
        ? Icon(
            Icons.check,
            size: size * 0.66,
            color: AppColors.accentForeground,
          )
        : null,
  );
}
