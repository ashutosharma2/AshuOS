import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/check_text.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/ashu_chip.dart';
import '../../../core/widgets/ashu_dialogs.dart';
import '../../../core/widgets/ashu_dropdown.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../core/widgets/ashu_text_field.dart';
import '../../../shared/models/life_area.dart';
import '../../../shared/utils/new_id.dart';
import '../../efforts/domain/effort.dart';
import '../../efforts/presentation/effort_providers.dart';
import '../../tasks/domain/duration_text.dart';
import '../domain/habit.dart';
import 'habit_providers.dart';

/// Opens the form for a new habit, already part of [system] when that is
/// given.
Future<void> addHabit(BuildContext context, {Effort? system}) =>
    showAshuSheet<void>(
      context,
      title: 'New habit',
      isForm: true,
      builder: (_) => _HabitForm(system: system),
    );

Future<void> editHabit(BuildContext context, Habit habit) =>
    showAshuSheet<void>(
      context,
      title: 'Edit habit',
      isForm: true,
      builder: (_) => _HabitForm(habit: habit),
    );

/// The steps in a text with one on each line.
List<String> stepsIn(String text) => [
  for (final line in text.split('\n'))
    if (line.trim().isNotEmpty) line.trim(),
];

/// What is wrong with the steps, or null when they are fine.
String? stepsProblem(String text) {
  final steps = stepsIn(text);
  if (steps.length > maxSteps) {
    return 'That is ${steps.length} steps. Keep it to $maxSteps.';
  }
  return steps.map(titleProblem).nonNulls.firstOrNull;
}

class _HabitForm extends ConsumerStatefulWidget {
  const _HabitForm({this.habit, this.system});

  final Habit? habit;
  final Effort? system;

  @override
  ConsumerState<_HabitForm> createState() => _HabitFormState();
}

class _HabitFormState extends ConsumerState<_HabitForm>
    with SavingForm<_HabitForm> {
  late final _title = TextEditingController(text: widget.habit?.title);
  late final _steps = TextEditingController(
    text: widget.habit?.steps.join('\n'),
  );
  late final _small = TextEditingController(text: widget.habit?.smallVersion);
  late final _days = {...?widget.habit?.days};
  late int? _minutes = widget.habit?.minutes;
  late String? _effortId = widget.habit?.effortId ?? widget.system?.id;
  late LifeArea? _area = widget.habit?.area ?? widget.system?.area;
  String? _titleError;
  String? _daysError;
  String? _stepsError;
  String? _smallError;
  String? _areaError;

  @override
  void dispose() {
    _title.dispose();
    _steps.dispose();
    _small.dispose();
    super.dispose();
  }

  void _save() {
    final area = _area;
    setState(() {
      _titleError = titleProblem(_title.text);
      _daysError = _days.isEmpty ? 'Choose at least one day.' : null;
      _stepsError = stepsProblem(_steps.text);
      _smallError = noteProblem(_small.text);
      _areaError = area == null ? 'Choose an area of life.' : null;
    });
    final problems = [
      _titleError,
      _daysError,
      _stepsError,
      _smallError,
      _areaError,
    ];
    if (problems.any((problem) => problem != null) || area == null) return;

    Habit filled(Habit? old) => Habit(
      id: old?.id ?? newId(),
      title: _title.text.trim(),
      area: area,
      days: _days,
      effortId: _effortId,
      minutes: _minutes,
      steps: stepsIn(_steps.text),
      smallVersion: _small.text.trim(),
      createdAt: old?.createdAt ?? ref.read(clockProvider)(),
      doneOn: old?.doneOn ?? const {},
    );
    final habits = ref.read(habitsProvider.notifier);
    submit(
      () => switch (widget.habit) {
        null => habits.add(filled(null)),
        final habit => habits.edit(habit.id, filled),
      },
    );
  }

  Future<void> _delete(Habit habit) async {
    final sure = await showAshuConfirm(
      context,
      title: 'Delete this habit?',
      message: [
        '“${habit.title}” will be gone for good.',
        if (habit.doneOn.isNotEmpty) 'Your history keeps the days you did it.',
      ].join(' '),
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (sure && mounted) {
      await submit(() => ref.read(habitsProvider.notifier).remove(habit.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final systems = [
      for (final effort in ref.watch(effortsProvider).value ?? const <Effort>[])
        if (effort.kind == EffortKind.system &&
            (effort.isOpen || effort.id == _effortId))
          effort,
    ];
    final habit = widget.habit;
    const gap = SizedBox(height: AppSpacing.standard);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AshuTextField(
          label: 'Habit',
          hint: 'Something you do again and again',
          controller: _title,
          error: _titleError,
          autofocus: habit == null,
        ),
        gap,
        const Text('Days', style: AppText.label),
        const SizedBox(height: AppSpacing.compact),
        Wrap(
          spacing: AppSpacing.compact,
          runSpacing: AppSpacing.compact,
          children: [
            for (final (i, name) in weekdayNames.indexed)
              AshuChip(
                label: name,
                selected: _days.contains(i + 1),
                onSelected: (on) => setState(() {
                  on ? _days.add(i + 1) : _days.remove(i + 1);
                  if (_days.isNotEmpty) _daysError = null;
                }),
              ),
          ],
        ),
        if (_daysError != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.micro),
            child: Text(
              _daysError!,
              style: AppText.metadata.copyWith(color: AppColors.danger),
            ),
          ),
        gap,
        AshuDropdown<int?>(
          label: 'How long',
          value: _minutes,
          options: [
            (null, 'Not sure'),
            for (final minutes in {
              5, 10, 15, 20, 30, 45, 60, 90, 120, ?_minutes, //
            }.toList()..sort())
              (minutes, durationText(minutes)),
          ],
          onChanged: (minutes) => setState(() => _minutes = minutes),
        ),
        gap,
        AshuTextField(
          label: 'What you do each time',
          hint: 'One step on each line',
          controller: _steps,
          error: _stepsError,
          maxLines: 4,
        ),
        gap,
        AshuTextField(
          label: 'On a hard day',
          hint: 'A tiny version that still counts',
          controller: _small,
          error: _smallError,
        ),
        if (systems.isNotEmpty) ...[
          gap,
          AshuDropdown<String?>(
            label: 'System',
            value: systems.any((s) => s.id == _effortId) ? _effortId : null,
            options: [
              (null, 'On its own'),
              for (final system in systems) (system.id, system.title),
            ],
            onChanged: (id) => setState(() {
              _effortId = id;
              _area =
                  systems.where((s) => s.id == id).firstOrNull?.area ?? _area;
            }),
          ),
        ],
        gap,
        AshuDropdown<LifeArea?>(
          label: 'Area of life',
          hint: 'Choose one',
          value: _area,
          error: _areaError,
          options: [for (final area in LifeArea.values) (area, area.label)],
          onChanged: (area) => setState(() {
            _area = area;
            _areaError = null;
          }),
        ),
        const SizedBox(height: AppSpacing.large),
        AshuFormActions(
          saveLabel: habit == null ? 'Add habit' : 'Save',
          onSave: _save,
          saving: saving,
          failure: failure,
          deleteLabel: 'Delete habit',
          onDelete: habit == null ? null : () => _delete(habit),
        ),
      ],
    );
  }
}
