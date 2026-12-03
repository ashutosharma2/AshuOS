import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import 'check_mark.dart';

/// A row with two parts: the round mark ticks it, and the rest opens it.
class TickRow extends StatelessWidget {
  const TickRow({
    required this.title,
    required this.done,
    required this.onDone,
    required this.onOpen,
    required this.child,
    this.details = const [],
    super.key,
  });

  final String title;
  final bool done;
  final ValueChanged<bool> onDone;
  final VoidCallback onOpen;

  /// Read aloud after the title.
  final List<String> details;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        container: true,
        checked: done,
        label: title,
        onTap: () => onDone(!done),
        excludeSemantics: true,
        child: InkWell(
          onTap: () => onDone(!done),
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: AppSizes.touchTarget + AppSpacing.micro,
            child: Center(child: CheckMark(done: done)),
          ),
        ),
      ),
      Expanded(
        child: Semantics(
          container: true,
          button: true,
          label: ['Edit $title', ...details].join(', '),
          onTap: onOpen,
          excludeSemantics: true,
          child: InkWell(
            onTap: onOpen,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.touchTarget + AppSpacing.micro,
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.micro,
                  AppSpacing.small,
                  AppSpacing.standard,
                  AppSpacing.small,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
