import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'ashu_button.dart';

/// Asks a yes or no question. Returns true only when the person confirms.
Future<bool> showAshuConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(message),
      ),
      actions: [
        AshuButton.secondary(
          label: cancelLabel,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: AppColors.danger)
              : null,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return answer ?? false;
}

/// Opens a panel that slides up from the bottom of the screen. A form passes
/// [isForm], so a stray tap or swipe never throws away what was typed.
Future<T?> showAshuSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  bool isForm = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    // Covers the navigation too, so you cannot wander off with a form open.
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: !isForm,
    enableDrag: !isForm,
    isDismissible: !isForm,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.cardPadding,
        isForm ? AppSpacing.large : 0,
        AppSpacing.cardPadding,
        AppSpacing.large + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: AppText.sectionTitle),
            ),
            const SizedBox(height: AppSpacing.standard),
            builder(context),
          ],
        ),
      ),
    ),
  );
}
