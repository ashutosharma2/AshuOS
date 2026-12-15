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
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goal_providers.dart';
import '../domain/effort.dart';
import 'effort_providers.dart';

/// What happened to a project or system in its form.
enum EffortChange { saved, deleted }

/// Opens the form for a new project or system, already linked to [goal] when
/// that is given. Returns its id, or null when cancelled.
Future<String?> addEffort(
  BuildContext context,
  EffortKind kind, {
  Goal? goal,
}) async {
  final id = newId();
  final change = await showAshuSheet<EffortChange>(
    context,
    title: 'New ${kind.label.toLowerCase()}',
    isForm: true,
    builder: (_) => _EffortForm(id: id, kind: kind, goal: goal),
  );
  return change == EffortChange.saved ? id : null;
}

Future<EffortChange?> editEffort(BuildContext context, Effort effort) =>
    showAshuSheet<EffortChange>(
      context,
      title: 'Edit ${effort.kind.label.toLowerCase()}',
      isForm: true,
      builder: (_) =>
          _EffortForm(id: effort.id, kind: effort.kind, effort: effort),
    );

class _EffortForm extends ConsumerStatefulWidget {
  const _EffortForm({
    required this.id,
    required this.kind,
    this.effort,
    this.goal,
  });

  final String id;
  final EffortKind kind;
  final Effort? effort;
  final Goal? goal;

  @override
  ConsumerState<_EffortForm> createState() => _EffortFormState();
}

class _EffortFormState extends ConsumerState<_EffortForm>
    with SavingForm<_EffortForm> {
  late final _title = TextEditingController(text: widget.effort?.title);
  late final _note = TextEditingController(text: widget.effort?.note);
  late String? _goalId = widget.effort?.goalId ?? widget.goal?.id;
  late LifeArea? _area = widget.effort?.area ?? widget.goal?.area;
  late DateTime? _targetDate = widget.effort?.targetDate;
  String? _titleError;
  String? _noteError;
  String? _areaError;

  bool get _isProject => widget.kind == EffortKind.project;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final area = _area;
    setState(() {
      _titleError = titleProblem(_title.text);
      _noteError = noteProblem(_note.text);
      _areaError = area == null ? 'Choose an area of life.' : null;
    });
    if (_titleError != null || _noteError != null || area == null) return;

    Effort filled(Effort? old) => Effort(
      id: widget.id,
      kind: widget.kind,
      title: _title.text.trim(),
      note: _note.text.trim(),
      area: area,
      goalId: _goalId,
      targetDate: _targetDate,
      createdAt: old?.createdAt ?? ref.read(clockProvider)(),
      endedAt: old?.endedAt,
    );
    final efforts = ref.read(effortsProvider.notifier);
    submit(
      () => widget.effort == null
          ? efforts.add(filled(null))
          : efforts.edit(widget.id, filled),
      result: EffortChange.saved,
    );
  }

  Future<void> _delete(Effort effort) async {
    final sure = await showAshuConfirm(
      context,
      title: 'Delete this ${effort.kind.label.toLowerCase()}?',
      message: [
        _isProject
            ? '“${effort.title}” will be gone for good. Its tasks stay.'
            : '“${effort.title}” and its habits will be gone for good. Its '
                  'tasks stay, and your history keeps what you did.',
        if (_isProject && !effort.isOpen)
          'Your history keeps that you finished it.',
      ].join(' '),
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (sure && mounted) {
      await submit(
        () => ref.read(effortsProvider.notifier).remove(effort.id),
        result: EffortChange.deleted,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final goals = ref.watch(goalsProvider).value ?? const <Goal>[];
    final effort = widget.effort;
    final name = widget.kind.label;
    const gap = SizedBox(height: AppSpacing.standard);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AshuTextField(
          label: name,
          hint: _isProject
              ? 'Something with an end, like a website'
              : 'Something that keeps going, like gym training',
          controller: _title,
          error: _titleError,
          autofocus: effort == null,
        ),
        gap,
        AshuTextField(
          label: _isProject ? 'What done looks like' : 'What it is for',
          controller: _note,
          error: _noteError,
          maxLines: 2,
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
            onChanged: (id) => setState(() {
              _goalId = id;
              _area = goals.where((g) => g.id == id).firstOrNull?.area ?? _area;
              if (_area != null) _areaError = null;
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
        if (_isProject) ...[
          gap,
          AshuDateField(
            label: 'Target date',
            value: _targetDate,
            today: dateOnly(ref.watch(clockProvider)()),
            onChanged: (date) => setState(() => _targetDate = date),
          ),
        ],
        const SizedBox(height: AppSpacing.large),
        AshuFormActions(
          saveLabel: effort == null ? 'Add ${name.toLowerCase()}' : 'Save',
          onSave: _save,
          saving: saving,
          failure: failure,
          deleteLabel: 'Delete ${name.toLowerCase()}',
          onDelete: effort == null ? null : () => _delete(effort),
        ),
      ],
    );
  }
}
