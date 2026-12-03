import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Says that what follows is invented, so it is never taken for real data.
class SampleNotice extends StatelessWidget {
  const SampleNotice({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.large),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.info_outline,
            size: 18,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: AppSpacing.compact),
        Expanded(
          child: Text(
            'Sample content. None of this is yours, and changes are not saved.',
            style: AppText.secondary,
          ),
        ),
      ],
    ),
  );
}
