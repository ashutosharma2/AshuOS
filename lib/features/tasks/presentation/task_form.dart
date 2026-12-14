import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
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
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goal_providers.dart';
import '../domain/duration_text.dart';
import '../domain/task.dart';
import 'task_providers.dart';

/// Opens the form for a new task, already linked to [goal] or [effort] and
/// planned for [day] when those are given.
Future<void> addTask(
  BuildContext context, {
  Goal? goal,
  Effort? effort,
  DateTime? day,
}) => showAshuSheet<void>(
  context,
  title: 'New task',
  isForm: true,
  builder: (_) => _TaskForm(goal: goal, effort: effort, day: day),
);

Future<void> editTask(BuildContext context, Task task) => showAshuSheet<void>(
  context,
  title: 'Edit task',
  isForm: true,
  builder: (_) => _TaskForm(task: task),
);

class _TaskForm extends ConsumerStatefulWidget {
  const _TaskForm({this.task, this.goal, this.effort, this.day});

  final Task? task;
  final Goal? goal;
  final Effort? effort;
  final DateTime? day;

  @override
  ConsumerState<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends ConsumerState<_TaskForm>
    with SavingForm<_TaskForm> {
  late final _title = TextEditingController(text: widget.task?.title);
  late DateTime? _day = widget.task?.day ?? widget.day;
  late int? _minutes = widget.task?.minutes;
  late String? _goalId =
      widget.task?.goalId ?? widget.effort?.goalId ?? widget.goal?.id;
  late String? _milestoneId = widget.task?.milestoneId;
  late String? _effortId = widget.task?.effortId ?? widget.effort?.id;
  late LifeArea? _area =
      widget.task?.area ?? widget.effort?.area ?? widget.goal?.area;
  late bool _isPriority = widget.task?.isPriority ?? false;
  String? _titleError;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _chooseGoal(Goal? goal) => setState(() {
    _goalId = goal?.id;
    _milestoneId = null;
    _area = goal?.area ?? _area;
  });

  /// A task has the same goal as its project or system (ADR-007).
  void _chooseEffort(Effort? effort) => setState(() {
    _effortId = effort?.id;
    if (effort == null) return;
    if (_goalId != effort.goalId) _milestoneId = null;
    _goalId = effort.goalId;
    _area = effort.area;
  });

  void _save() {
    final problem = titleProblem(_title.text);
    setState(() => _titleError = problem);
    if (problem != null) return;

    final old = widget.task;
    submit(
      () => ref
          .read(tasksProvider.notifier)
          .save(
            Task(
              id: old?.id ?? newId(),
              title: _title.text.trim(),
              area: _area,
              goalId: _goalId,
              milestoneId: _milestoneId,
              effortId: _effortId,
              day: _day,
              minutes: _minutes,
              isPriority: _isPriority,
              createdAt: old?.createdAt ?? ref.read(clockProvider)(),
              completedAt: old?.completedAt,
            ),
          ),
    );
  }

  Future<void> _delete(Task task) async {
    final sure = await showAshuConfirm(
      context,
      title: 'Delete this task?',
      message: [
        '“${task.title}” will be gone for good.',
        if (task.isDone) 'Your history keeps that you finished it.',
      ].join(' '),
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (sure && mounted) {
      await submit(() => ref.read(tasksProvider.notifier).remove(task.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final goals = ref.watch(goalsProvider).value ?? const <Goal>[];
    final goal = goals.where((g) => g.id == _goalId).firstOrNull;
    final efforts = ref.watch(effortsProvider).value ?? const <Effort>[];
    final effort = efforts.where((e) => e.id == _effortId).firstOrNull;
    final task = widget.task;
    const gap = SizedBox(height: AppSpacing.standard);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AshuTextField(
          label: 'What needs doing',
          controller: _title,
          error: _titleError,
          autofocus: task == null,
          onSubmitted: (_) => _save(),
        ),
        gap,
        AshuDateField(
          label: 'Day',
          value: _day,
          today: dateOnly(ref.watch(clockProvider)()),
          emptyText: 'Any day',
          onChanged: (day) => setState(() => _day = day),
        ),
        gap,
        AshuDropdown<int?>(
          label: 'How long',
          value: _minutes,
          options: [
            (null, 'Not sure'),
            for (final minutes in _estimates(_minutes))
              (minutes, durationText(minutes)),
          ],
          onChanged: (minutes) => setState(() => _minutes = minutes),
        ),
        if (efforts.isNotEmpty) ...[
          gap,
          AshuDropdown<String?>(
            label: 'Project or system',
            value: effort?.id,
            options: [
              (null, 'None'),
              for (final e in efforts)
                if (e.isOpen || e.id == _effortId) (e.id, e.title),
            ],
            onChanged: (id) =>
                _chooseEffort(efforts.where((e) => e.id == id).firstOrNull),
          ),
        ],
        if (effort != null) ...[
          gap,
          Text(
            goal == null
                ? 'This ${effort.kind.label.toLowerCase()} has no goal.'
                : 'Goal: ${goal.title}',
            style: AppText.secondary,
          ),
        ] else if (goals.isNotEmpty) ...[
          gap,
          AshuDropdown<String?>(
            label: 'Goal',
            value: goal?.id,
            options: [
              (null, 'No goal'),
              for (final g in goals)
                if (!g.isDone || g.id == _goalId) (g.id, g.title),
            ],
            onChanged: (id) =>
                _chooseGoal(goals.where((g) => g.id == id).firstOrNull),
          ),
        ],
        if (goal != null && goal.milestones.isNotEmpty) ...[
          gap,
          AshuDropdown<String?>(
            label: 'Milestone',
            value: goal.milestone(_milestoneId)?.id,
            options: [
              (null, 'No milestone'),
              for (final m in goal.milestones) (m.id, m.title),
            ],
            onChanged: (id) => setState(() => _milestoneId = id),
          ),
        ],
        gap,
        AshuDropdown<LifeArea?>(
          label: 'Area of life',
          value: _area,
          options: [
            (null, 'No area'),
            for (final area in LifeArea.values) (area, area.label),
          ],
          onChanged: (area) => setState(() => _area = area),
        ),
        const SizedBox(height: AppSpacing.compact),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Do this first', style: AppText.label),
          value: _isPriority,
          onChanged: (on) => setState(() => _isPriority = on),
        ),
        gap,
        AshuFormActions(
          saveLabel: task == null ? 'Add task' : 'Save',
          onSave: _save,
          saving: saving,
          failure: failure,
          deleteLabel: 'Delete task',
          onDelete: task == null ? null : () => _delete(task),
        ),
      ],
    );
  }
}

/// The estimates on offer, with the task's own among them.
List<int> _estimates(int? own) =>
    {10, 15, 20, 30, 45, 60, 90, 120, 180, 240, ?own}.toList()..sort();
