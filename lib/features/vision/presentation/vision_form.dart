import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/check_text.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/ashu_dialogs.dart';
import '../../../core/widgets/ashu_dropdown.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../core/widgets/ashu_text_field.dart';
import '../../../shared/utils/new_id.dart';
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goal_providers.dart';
import '../domain/vision_item.dart';
import 'vision_providers.dart';

Future<void> addVisionNote(BuildContext context) => showAshuSheet<void>(
  context,
  title: 'New note',
  isForm: true,
  builder: (_) => const _VisionForm(),
);

/// Asks for the words that go with a photo that was just chosen, and puts it
/// on the board.
Future<void> addVisionPhoto(BuildContext context, PickedPhoto photo) =>
    showAshuSheet<void>(
      context,
      title: 'New photo',
      isForm: true,
      builder: (_) => _VisionForm(photo: photo),
    );

Future<void> editVisionItem(BuildContext context, VisionItem item) =>
    showAshuSheet<void>(
      context,
      title: item.isPhoto ? 'Edit photo' : 'Edit note',
      isForm: true,
      builder: (_) => _VisionForm(item: item),
    );

class _VisionForm extends ConsumerStatefulWidget {
  const _VisionForm({this.item, this.photo});

  final VisionItem? item;
  final PickedPhoto? photo;

  @override
  ConsumerState<_VisionForm> createState() => _VisionFormState();
}

class _VisionFormState extends ConsumerState<_VisionForm>
    with SavingForm<_VisionForm> {
  /// The same one when saving is tried again, so no photo is left behind.
  late final _id = widget.item?.id ?? newId();
  late final _words = TextEditingController(text: widget.item?.words);
  late final _source = TextEditingController(text: widget.item?.source);
  late String? _goalId = widget.item?.goalId;
  String? _wordsError;
  String? _sourceError;

  bool get _isPhoto => widget.photo != null || (widget.item?.isPhoto ?? false);

  @override
  void dispose() {
    _words.dispose();
    _source.dispose();
    super.dispose();
  }

  void _save() {
    setState(() {
      _wordsError = wordsProblem(_words.text, isPhoto: _isPhoto);
      _sourceError = noteProblem(_source.text);
    });
    if (_wordsError != null || _sourceError != null) return;

    VisionItem filled(VisionItem item) => item.described(
      words: _words.text.trim(),
      source: _source.text.trim(),
      goalId: _goalId,
    );
    final board = ref.read(visionProvider.notifier);
    final item = widget.item;
    submit(
      () => item != null
          ? board.edit(item.id, filled)
          : board.add(
              filled(
                VisionItem(
                  id: _id,
                  createdAt: ref.read(clockProvider)(),
                  photoRatio: widget.photo?.ratio,
                  // The board finds the place.
                  x: 0,
                  y: 0,
                  size: maxVisionSize,
                ),
              ),
              photo: widget.photo?.bytes,
            ),
    );
  }

  Future<void> _delete(VisionItem item) async {
    final sure = await showAshuConfirm(
      context,
      title: item.isPhoto ? 'Delete this photo?' : 'Delete this note?',
      message: item.isPhoto
          ? 'It will be gone from AshuOS for good. The one in your photo '
                'library stays.'
          : '“${item.words}” will be gone for good.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (sure && mounted) {
      await submit(() => ref.read(visionProvider.notifier).remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final goals = ref.watch(goalsProvider).value ?? const <Goal>[];
    final item = widget.item;
    final photo = widget.photo;
    const gap = SizedBox(height: AppSpacing.standard);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (photo != null) ...[
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ClipRRect(
                borderRadius: AppRadii.button,
                child: Image.memory(
                  photo.bytes,
                  cacheHeight: (220 * MediaQuery.devicePixelRatioOf(context))
                      .round(),
                  semanticLabel: 'The photo you chose',
                ),
              ),
            ),
          ),
          gap,
        ],
        AshuTextField(
          label: _isPhoto ? 'Why it is here' : 'Note',
          hint: _isPhoto
              ? 'What you want, or who you want to become'
              : 'A line worth seeing often',
          controller: _words,
          error: _wordsError,
          maxLines: 3,
          autofocus: item == null && !_isPhoto,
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
        if (_isPhoto) ...[
          gap,
          AshuTextField(
            label: 'Where it comes from',
            hint: 'A photographer, a magazine or a link',
            controller: _source,
            error: _sourceError,
          ),
        ],
        const SizedBox(height: AppSpacing.large),
        AshuFormActions(
          saveLabel: item != null
              ? 'Save'
              : _isPhoto
              ? 'Add photo'
              : 'Add note',
          onSave: _save,
          saving: saving,
          failure: failure,
          deleteLabel: 'Delete',
          onDelete: item == null ? null : () => _delete(item),
        ),
      ],
    );
  }
}
