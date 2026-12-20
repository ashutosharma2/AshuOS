import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/ashu_dialogs.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../core/widgets/ashu_text_field.dart';
import '../domain/month_view.dart';
import 'year_providers.dart';

/// Asks what a month is about.
Future<void> editTheme(BuildContext context, MonthView view) =>
    showAshuSheet<void>(
      context,
      title:
          'Theme for '
          '${MaterialLocalizations.of(context).formatMonthYear(view.month)}',
      isForm: true,
      builder: (_) => _ThemeForm(view),
    );

class _ThemeForm extends ConsumerStatefulWidget {
  const _ThemeForm(this.view);

  final MonthView view;

  @override
  ConsumerState<_ThemeForm> createState() => _ThemeFormState();
}

class _ThemeFormState extends ConsumerState<_ThemeForm>
    with SavingForm<_ThemeForm> {
  late final _theme = TextEditingController(text: widget.view.theme);
  String? _error;

  @override
  void dispose() {
    _theme.dispose();
    super.dispose();
  }

  void _save() {
    setState(() => _error = themeProblem(_theme.text));
    if (_error != null) return;
    submit(
      () => ref
          .read(themesProvider.notifier)
          .save(widget.view.month, _theme.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AshuTextField(
        label: 'Theme',
        hint: 'One line, such as “Finish what I start”',
        helper: 'Home shows it all month. Leave it empty for no theme.',
        controller: _theme,
        error: _error,
        autofocus: true,
        onSubmitted: (_) => _save(),
      ),
      const SizedBox(height: AppSpacing.large),
      AshuFormActions(
        saveLabel: 'Save',
        onSave: _save,
        saving: saving,
        failure: failure,
      ),
    ],
  );
}
