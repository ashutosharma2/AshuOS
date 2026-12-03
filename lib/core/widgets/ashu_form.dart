import 'dart:developer';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'ashu_button.dart';

const _couldNotSave = 'Could not save that. Try again.';

/// Waits for a change to be saved, and says so when it could not be.
Future<bool> saveOrSay(BuildContext context, Future<void> change) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await change;
    return true;
  } on Object catch (error, stack) {
    log(_couldNotSave, error: error, stackTrace: stack);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text(_couldNotSave)));
    return false;
  }
}

/// Saving, for a form inside a sheet. The form closes only once the change is
/// saved. If it could not be, what was typed stays.
mixin SavingForm<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  bool saving = false;
  String? failure;

  Future<void> submit(Future<void> Function() change, {Object? result}) async {
    if (saving) return;
    setState(() {
      saving = true;
      failure = null;
    });
    try {
      await change();
      if (mounted) Navigator.of(context).pop(result);
    } on Object catch (error, stack) {
      log(_couldNotSave, error: error, stackTrace: stack);
      if (!mounted) return;
      setState(() {
        saving = false;
        failure = _couldNotSave;
      });
    }
  }
}

/// The buttons at the end of a form.
class AshuFormActions extends StatelessWidget {
  const AshuFormActions({
    required this.saveLabel,
    required this.onSave,
    required this.saving,
    required this.failure,
    this.deleteLabel,
    this.onDelete,
    super.key,
  });

  final String saveLabel;
  final VoidCallback onSave;
  final bool saving;
  final String? failure;
  final String? deleteLabel;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (failure != null)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.standard),
          child: Semantics(
            liveRegion: true,
            child: Text(
              failure!,
              style: AppText.body.copyWith(color: AppColors.danger),
            ),
          ),
        ),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: AppSpacing.small,
        runSpacing: AppSpacing.small,
        children: [
          Wrap(
            spacing: AppSpacing.small,
            runSpacing: AppSpacing.small,
            children: [
              AshuButton.primary(
                label: saveLabel,
                busy: saving,
                onPressed: onSave,
              ),
              AshuButton.secondary(
                label: 'Cancel',
                onPressed: saving ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
          if (onDelete != null)
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: saving ? null : onDelete,
              child: Text(deleteLabel!),
            ),
        ],
      ),
    ],
  );
}
