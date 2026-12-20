import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/check_text.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/ashu_date_field.dart';
import '../../../core/widgets/ashu_dialogs.dart';
import '../../../core/widgets/ashu_dropdown.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../core/widgets/ashu_text_field.dart';
import '../../../shared/utils/dates.dart';
import '../../../shared/utils/new_id.dart';
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goal_providers.dart';
import '../domain/measure.dart';
import 'number_providers.dart';
import 'number_text.dart';

/// What happened to a number in its form.
enum NumberChange { saved, deleted }

/// Opens the form for a new number. Returns its id, or null when cancelled.
Future<String?> addNumber(BuildContext context) async {
  final id = newId();
  final change = await showAshuSheet<NumberChange>(
    context,
    title: 'New number',
    isForm: true,
    builder: (_) => _NumberForm(id: id),
  );
  return change == NumberChange.saved ? id : null;
}

Future<NumberChange?> editNumber(BuildContext context, Measure measure) =>
    showAshuSheet<NumberChange>(
      context,
      title: 'Edit number',
      isForm: true,
      builder: (_) => _NumberForm(id: measure.id, measure: measure),
    );

/// Asks for the value of one day: today, unless another [day] is given.
Future<void> writeValue(
  BuildContext context,
  Measure measure, {
  DateTime? day,
}) => showAshuSheet<void>(
  context,
  title: measure.title,
  isForm: true,
  builder: (_) => _ValueForm(measure, day: day),
);

/// A number as it can be typed again.
String _typed(BuildContext context, double? value) =>
    value == null ? '' : numberText(context, value);

const _numberKeys = TextInputType.numberWithOptions(decimal: true);

class _NumberForm extends ConsumerStatefulWidget {
  const _NumberForm({required this.id, this.measure});

  final String id;
  final Measure? measure;

  @override
  ConsumerState<_NumberForm> createState() => _NumberFormState();
}

class _NumberFormState extends ConsumerState<_NumberForm>
    with SavingForm<_NumberForm> {
  late final _title = TextEditingController(text: widget.measure?.title);
  late final _unit = TextEditingController(text: widget.measure?.unit);
  final _target = TextEditingController();
  late String? _goalId = widget.measure?.goalId;
  String? _titleError;
  String? _unitError;
  String? _targetError;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _target.text = _typed(context, widget.measure?.target);
  }

  @override
  void dispose() {
    _title.dispose();
    _unit.dispose();
    _target.dispose();
    super.dispose();
  }

  void _save() {
    setState(() {
      _titleError = titleProblem(_title.text);
      _unitError = unitProblem(_unit.text);
      _targetError = numberProblem(_target.text, isOptional: true);
    });
    if (_titleError != null || _unitError != null || _targetError != null) {
      return;
    }
    Measure filled(Measure? old) => Measure(
      id: widget.id,
      title: _title.text.trim(),
      unit: _unit.text.trim(),
      goalId: _goalId,
      target: readNumber(_target.text),
      createdAt: old?.createdAt ?? ref.read(clockProvider)(),
      values: old?.values ?? const {},
    );
    final measures = ref.read(measuresProvider.notifier);
    submit(
      () => widget.measure == null
          ? measures.add(filled(null))
          : measures.edit(widget.id, filled),
      result: NumberChange.saved,
    );
  }

  Future<void> _delete(Measure measure) async {
    final count = measure.values.length;
    final sure = await showAshuConfirm(
      context,
      title: 'Delete this number?',
      message: count == 0
          ? '“${measure.title}” will be gone for good.'
          : '“${measure.title}” and its $count '
                '${count == 1 ? 'value' : 'values'} will be gone for good.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (sure && mounted) {
      await submit(
        () => ref.read(measuresProvider.notifier).remove(measure.id),
        result: NumberChange.deleted,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final goals = ref.watch(goalsProvider).value ?? const <Goal>[];
    final measure = widget.measure;
    const gap = SizedBox(height: AppSpacing.standard);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AshuTextField(
          label: 'Name',
          hint: 'Such as Weight or Pages read',
          controller: _title,
          error: _titleError,
          autofocus: measure == null,
        ),
        gap,
        AshuTextField(
          label: 'Unit',
          hint: 'Such as kg. It can stay empty',
          controller: _unit,
          error: _unitError,
          capitalization: TextCapitalization.none,
        ),
        gap,
        AshuTextField(
          label: 'Target',
          hint: 'The value you want to get to, if there is one',
          controller: _target,
          error: _targetError,
          keyboardType: _numberKeys,
        ),
        if (goals.isNotEmpty) ...[
          gap,
          AshuDropdown<String?>(
            label: 'Goal',
            value: goals.any((g) => g.id == _goalId) ? _goalId : null,
            options: [
              (null, 'No goal'),
              for (final g in goals)
                if (!g.isDone || g.id == _goalId) (g.id, g.title),
            ],
            onChanged: (id) => setState(() => _goalId = id),
          ),
        ],
        const SizedBox(height: AppSpacing.large),
        AshuFormActions(
          saveLabel: measure == null ? 'Add number' : 'Save',
          onSave: _save,
          saving: saving,
          failure: failure,
          deleteLabel: 'Delete number',
          onDelete: measure == null ? null : () => _delete(measure),
        ),
      ],
    );
  }
}

class _ValueForm extends ConsumerStatefulWidget {
  const _ValueForm(this.measure, {this.day});

  final Measure measure;
  final DateTime? day;

  @override
  ConsumerState<_ValueForm> createState() => _ValueFormState();
}

class _ValueFormState extends ConsumerState<_ValueForm>
    with SavingForm<_ValueForm> {
  late final DateTime _today = dateOnly(ref.read(clockProvider)());
  late DateTime _day = widget.day ?? _today;
  final _value = TextEditingController();
  String? _valueError;
  String? _dayError;
  bool _ready = false;

  double? get _saved => widget.measure.values[_day];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _value.text = _typed(context, _saved);
  }

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  void _choose(DateTime? day) {
    if (day == null) return;
    setState(() {
      // A day that has a value shows it, so it is never replaced unseen.
      final typed = _value.text == _typed(context, _saved);
      _day = dateOnly(day);
      _dayError = _day.isAfter(_today) ? 'Choose today or earlier.' : null;
      if (typed || _saved != null) _value.text = _typed(context, _saved);
    });
  }

  void _save() {
    setState(() => _valueError = numberProblem(_value.text));
    if (_valueError != null || _dayError != null) return;
    _put(readNumber(_value.text));
  }

  void _put(double? value) => submit(
    () => ref
        .read(measuresProvider.notifier)
        .edit(widget.measure.id, (measure) => measure.withValue(_day, value)),
  );

  @override
  Widget build(BuildContext context) {
    final unit = widget.measure.unit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AshuTextField(
          label: unit.isEmpty ? 'Value' : 'Value in $unit',
          controller: _value,
          error: _valueError,
          autofocus: true,
          keyboardType: _numberKeys,
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: AppSpacing.standard),
        AshuDateField(
          label: 'Day',
          value: _day,
          today: _today,
          onChanged: _choose,
          canClear: false,
          error: _dayError,
        ),
        const SizedBox(height: AppSpacing.large),
        AshuFormActions(
          saveLabel: 'Save',
          onSave: _save,
          saving: saving,
          failure: failure,
          deleteLabel: 'Remove value',
          onDelete: _saved == null ? null : () => _put(null),
        ),
      ],
    );
  }
}
