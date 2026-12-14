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
import '../../../shared/models/life_area.dart';
import '../../../shared/utils/dates.dart';
import '../../../shared/utils/new_id.dart';
import '../../efforts/domain/effort.dart';
import '../../efforts/presentation/effort_providers.dart';
import '../../tasks/presentation/task_providers.dart';
import '../domain/goal.dart';
import 'goal_providers.dart';

/// What happened to a goal in its form.
enum GoalChange { saved, deleted }

/// Opens the form for a new goal. Returns its id, or null when cancelled.
Future<String?> addGoal(BuildContext context) async {
  final id = newId();
  final change = await showAshuSheet<GoalChange>(
    context,
    title: 'New goal',
    isForm: true,
    builder: (_) => _GoalForm(id: id),
  );
  return change == GoalChange.saved ? id : null;
}

Future<GoalChange?> editGoal(BuildContext context, Goal goal) =>
    showAshuSheet<GoalChange>(
      context,
      title: 'Edit goal',
      isForm: true,
      builder: (_) => _GoalForm(id: goal.id, goal: goal),
    );

class _GoalForm extends ConsumerStatefulWidget {
  const _GoalForm({required this.id, this.goal});

  final String id;
  final Goal? goal;

  @override
  ConsumerState<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<_GoalForm>
    with SavingForm<_GoalForm> {
  late final _title = TextEditingController(text: widget.goal?.title);
  late final _why = TextEditingController(text: widget.goal?.why);
  late LifeArea? _area = widget.goal?.area;
  late DateTime? _targetDate = widget.goal?.targetDate;
  String? _titleError;
  String? _whyError;
  String? _areaError;

  @override
  void dispose() {
    _title.dispose();
    _why.dispose();
    super.dispose();
  }

  void _save() {
    final area = _area;
    setState(() {
      _titleError = titleProblem(_title.text);
      _whyError = noteProblem(_why.text);
      _areaError = area == null ? 'Choose an area of life.' : null;
    });
    if (_titleError != null || _whyError != null || area == null) return;

    Goal filled(Goal? old) => Goal(
      id: widget.id,
      title: _title.text.trim(),
      why: _why.text.trim(),
      area: area,
      targetDate: _targetDate,
      milestones: old?.milestones ?? const [],
      createdAt: old?.createdAt ?? ref.read(clockProvider)(),
      completedAt: old?.completedAt,
    );
    final goals = ref.read(goalsProvider.notifier);
    submit(
      () => widget.goal == null
          ? goals.add(filled(null))
          : goals.edit(widget.id, filled),
      result: GoalChange.saved,
    );
  }

  Future<void> _delete(Goal goal) async {
    final tasks = (ref.read(tasksProvider).value ?? const [])
        .where((task) => task.goalId == goal.id)
        .length;
    final efforts = [
      for (final effort in ref.read(effortsProvider).value ?? const <Effort>[])
        if (effort.goalId == goal.id) effort.kind,
    ];
    final staying = whatStays(
      tasks: tasks,
      projects: efforts.where((kind) => kind == EffortKind.project).length,
      systems: efforts.where((kind) => kind == EffortKind.system).length,
    );
    final sure = await showAshuConfirm(
      context,
      title: 'Delete this goal?',
      message: [
        '“${goal.title}” and its milestones will be gone for good.',
        ?staying,
        if (goal.isDone || goal.doneCount > 0)
          'Your history keeps what you finished.',
      ].join(' '),
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (sure && mounted) {
      await submit(
        () => ref.read(goalsProvider.notifier).remove(goal.id),
        result: GoalChange.deleted,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Read while deleting, to say what stays.
    ref
      ..watch(tasksProvider)
      ..watch(effortsProvider);
    final goal = widget.goal;
    const gap = SizedBox(height: AppSpacing.standard);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AshuTextField(
          label: 'Goal',
          hint: 'Something you can finish',
          controller: _title,
          error: _titleError,
          autofocus: goal == null,
        ),
        gap,
        AshuTextField(
          label: 'Why it matters',
          hint: 'The person you want to become, or the life you want',
          controller: _why,
          error: _whyError,
          maxLines: 3,
        ),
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
        gap,
        AshuDateField(
          label: 'Target date',
          value: _targetDate,
          today: dateOnly(ref.watch(clockProvider)()),
          onChanged: (date) => setState(() => _targetDate = date),
        ),
        const SizedBox(height: AppSpacing.large),
        AshuFormActions(
          saveLabel: goal == null ? 'Add goal' : 'Save',
          onSave: _save,
          saving: saving,
          failure: failure,
          deleteLabel: 'Delete goal',
          onDelete: goal == null ? null : () => _delete(goal),
        ),
      ],
    );
  }
}

/// What is left behind when a goal is deleted, or null when nothing is.
String? whatStays({
  required int tasks,
  required int projects,
  required int systems,
}) {
  final parts = [
    for (final (count, name) in [
      (tasks, 'task'),
      (projects, 'project'),
      (systems, 'system'),
    ])
      if (count > 0) '$count $name${count == 1 ? '' : 's'}',
  ];
  if (parts.isEmpty) return null;
  final list = parts.length == 1
      ? parts.single
      : '${parts.take(parts.length - 1).join(', ')} and ${parts.last}';
  final stay = tasks + projects + systems == 1 ? 'stays' : 'stay';
  return 'Its $list $stay, without a goal.';
}
