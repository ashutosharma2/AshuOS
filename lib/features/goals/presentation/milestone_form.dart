import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/check_text.dart';
import '../../../core/widgets/ashu_dialogs.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../core/widgets/ashu_text_field.dart';
import '../../../shared/utils/new_id.dart';
import '../domain/goal.dart';
import 'goal_providers.dart';

Future<void> addMilestone(BuildContext context, String goalId) =>
    showAshuSheet<void>(
      context,
      title: 'New milestone',
      isForm: true,
      builder: (_) => _MilestoneForm(goalId: goalId),
    );

Future<void> editMilestone(
  BuildContext context,
  String goalId,
  Milestone milestone,
) => showAshuSheet<void>(
  context,
  title: 'Edit milestone',
  isForm: true,
  builder: (_) => _MilestoneForm(goalId: goalId, milestone: milestone),
);

class _MilestoneForm extends ConsumerStatefulWidget {
  const _MilestoneForm({required this.goalId, this.milestone});

  final String goalId;
  final Milestone? milestone;

  @override
  ConsumerState<_MilestoneForm> createState() => _MilestoneFormState();
}

class _MilestoneFormState extends ConsumerState<_MilestoneForm>
    with SavingForm<_MilestoneForm> {
  late final _title = TextEditingController(text: widget.milestone?.title);
  late final _doneWhen = TextEditingController(
    text: widget.milestone?.doneWhen,
  );
  String? _titleError;
  String? _doneWhenError;

  @override
  void dispose() {
    _title.dispose();
    _doneWhen.dispose();
    super.dispose();
  }

  void _save() {
    setState(() {
      _titleError = titleProblem(_title.text);
      _doneWhenError = noteProblem(_doneWhen.text);
    });
    if (_titleError != null || _doneWhenError != null) return;

    final id = widget.milestone?.id ?? newId();
    submit(
      () => ref
          .read(goalsProvider.notifier)
          .edit(
            widget.goalId,
            (goal) => goal.withMilestone(
              Milestone(
                id: id,
                title: _title.text.trim(),
                doneWhen: _doneWhen.text.trim(),
                completedAt: goal.milestone(id)?.completedAt,
              ),
            ),
          ),
    );
  }

  Future<void> _delete(Milestone milestone) async {
    final sure = await showAshuConfirm(
      context,
      title: 'Delete this milestone?',
      message: [
        '“${milestone.title}” will be gone for good. Its tasks stay.',
        if (milestone.isDone) 'Your history keeps that you finished it.',
      ].join(' '),
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (sure && mounted) {
      await submit(
        () => ref
            .read(goalsProvider.notifier)
            .removeMilestone(widget.goalId, milestone.id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final milestone = widget.milestone;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AshuTextField(
          label: 'Milestone',
          controller: _title,
          error: _titleError,
          autofocus: milestone == null,
        ),
        const SizedBox(height: AppSpacing.standard),
        AshuTextField(
          label: 'Done when',
          hint: 'How you will know it is finished',
          controller: _doneWhen,
          error: _doneWhenError,
          maxLines: 2,
        ),
        const SizedBox(height: AppSpacing.large),
        AshuFormActions(
          saveLabel: milestone == null ? 'Add milestone' : 'Save',
          onSave: _save,
          saving: saving,
          failure: failure,
          deleteLabel: 'Delete milestone',
          onDelete: milestone == null ? null : () => _delete(milestone),
        ),
      ],
    );
  }
}
