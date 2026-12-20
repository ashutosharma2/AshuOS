import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// A text field with its label above it, so the label stays in view.
class AshuTextField extends StatelessWidget {
  const AshuTextField({
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.error,
    this.enabled = true,
    this.maxLines = 1,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.isSecret = false,
    this.keyboardType,
    this.capitalization = TextCapitalization.sentences,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;

  /// Says what is wrong and how to fix it. Replaces [helper] while set.
  final String? error;
  final bool enabled;
  final int maxLines;
  final ValueChanged<String>? onChanged;

  /// Called when the person presses Enter or Done.
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  /// Hides what is typed, and keeps the keyboard from learning it.
  final bool isSecret;

  /// Which keys a phone offers. Letters unless set.
  final TextInputType? keyboardType;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: Text(label, style: AppText.label)),
        const SizedBox(height: AppSpacing.compact),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            enabled: enabled,
            maxLines: maxLines,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            autofocus: autofocus,
            obscureText: isSecret,
            autocorrect: !isSecret,
            enableSuggestions: !isSecret,
            textCapitalization: isSecret
                ? TextCapitalization.none
                : capitalization,
            keyboardType: keyboardType,
            style: AppText.body,
            decoration: InputDecoration(
              hintText: hint,
              helperText: helper,
              errorText: error,
            ),
          ),
        ),
      ],
    );
  }
}
