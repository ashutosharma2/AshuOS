import 'package:material_ui/material_ui.dart';

import '../theme/app_breakpoints.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// The frame every main screen shares: a title, then scrolling content.
class AshuPage extends StatelessWidget {
  const AshuPage({
    required this.title,
    required this.children,
    this.subtitle,
    this.leading,
    super.key,
  });

  final String title;
  final String? subtitle;

  /// Shown above the title, such as a back button.
  final Widget? leading;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final size = AppBreakpoints.forWidth(MediaQuery.sizeOf(context).width);
    final side = switch (size) {
      ScreenSize.mobile => AppSpacing.standard,
      ScreenSize.tablet => AppSpacing.large,
      ScreenSize.desktop => AppSpacing.section,
    };

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          side,
          size == ScreenSize.mobile ? AppSpacing.cardPadding : side,
          side,
          AppSpacing.major,
        ),
        child: Align(
          alignment: AlignmentDirectional.topStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.maxContent),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (leading != null) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: leading,
                  ),
                  const SizedBox(height: AppSpacing.compact),
                ],
                Semantics(
                  header: true,
                  child: Text(title, style: AppText.pageTitle),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: AppSpacing.micro),
                  Text(subtitle!, style: AppText.secondary),
                ],
                const SizedBox(height: AppSpacing.section),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
