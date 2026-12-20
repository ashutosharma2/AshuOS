import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// The title above a group of content, with an optional action beside it.
class AshuSectionHeader extends StatelessWidget {
  const AshuSectionHeader({required this.title, this.action, super.key});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.small),
      child: SizedBox(
        width: double.infinity,
        // With large text the action moves below the title.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.compact,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: AppText.sectionTitle),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}
