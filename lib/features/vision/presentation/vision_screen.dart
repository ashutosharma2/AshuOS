import 'dart:developer';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/destinations.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_states.dart';
import '../domain/vision_item.dart';
import 'vision_board.dart';
import 'vision_form.dart';
import 'vision_providers.dart';

/// The vision board: photos and notes to arrange by hand (ADR-012).
class VisionScreen extends ConsumerStatefulWidget {
  const VisionScreen({super.key});

  @override
  ConsumerState<VisionScreen> createState() => _VisionScreenState();
}

class _VisionScreenState extends ConsumerState<VisionScreen> {
  String? _selected;

  /// The selected item while it is being moved, before that is saved.
  VisionItem? _draft;
  bool _picking = false;

  VisionNotifier get _board => ref.read(visionProvider.notifier);

  Future<void> _addPhoto() async {
    setState(() => _picking = true);
    final messenger = ScaffoldMessenger.of(context);
    PickedPhoto? photo;
    try {
      photo = await ref.read(photoPickerProvider).pick();
    } on Object catch (error, stack) {
      log('Could not open a photo', error: error, stackTrace: stack);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              error is PhotoProblem
                  ? error.message
                  : 'Could not open your photos. Try again.',
            ),
          ),
        );
    }
    if (!mounted) return;
    setState(() => _picking = false);
    if (photo != null) await addVisionPhoto(context, photo);
  }

  void _select(String? id) => setState(() {
    _selected = id;
    _draft = null;
  });

  void _move(VisionItem item) => setState(() => _draft = item);

  Future<void> _place(VisionItem item) async {
    _move(item);
    await saveOrSay(
      context,
      _board.edit(
        item.id,
        (now) => now.placed(
          x: item.x,
          y: item.y,
          size: item.size,
          angle: item.angle,
        ),
      ),
    );
    // Unless it has been moved again in the meantime.
    if (mounted && identical(_draft, item)) setState(() => _draft = null);
  }

  Future<void> _tidyUp(List<VisionItem> before) async {
    final messenger = ScaffoldMessenger.of(context);
    _select(null);
    final board = _board;
    if (!await saveOrSay(context, board.tidyUp())) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Your board is tidy.'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              if (mounted) saveOrSay(context, board.putBack(before));
            },
          ),
        ),
      );
  }

  void _openFullScreen(List<VisionItem> items) {
    _select(null);
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _FullScreen(items),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(visionProvider);
    final items = [
      for (final item in value.value ?? const <VisionItem>[])
        item.id == _draft?.id ? _draft! : item,
    ];
    final selected = items.where((item) => item.id == _selected).firstOrNull;
    return Scaffold(
      body: AshuPage(
        title: 'Vision board',
        subtitle: 'The life you want, in pictures and words.',
        leading: AshuButton.quiet(
          label: 'Goals',
          icon: Icons.arrow_back,
          onPressed: () => context.go(Destination.goals.path),
        ),
        actions: [
          AshuButton.primary(
            label: 'Add photo',
            icon: Icons.add_photo_alternate_outlined,
            busy: _picking,
            onPressed: _addPhoto,
          ),
          AshuButton.secondary(
            label: 'Add note',
            onPressed: () => addVisionNote(context),
          ),
        ],
        children: [
          AshuAsync<List<VisionItem>>(
            value: value,
            what: 'your vision board',
            onRetry: () {
              reopenDatabase(ref);
              ref.invalidate(visionProvider);
            },
            isEmpty: (items) => items.isEmpty,
            empty: const AshuEmptyState(
              icon: Icons.dashboard_customize_outlined,
              title: 'An empty board',
              message:
                  'Start with a photo of something you want, or a line you '
                  'want to live by. Each day Home shows you one of them.',
            ),
            builder: (saved) => Align(
              alignment: AlignmentDirectional.topStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppSizes.maxBoard),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Above the board, which can grow very tall.
                    const Text(
                      'Tap something to move, resize or tilt it.',
                      style: AppText.secondary,
                    ),
                    Wrap(
                      spacing: AppSpacing.compact,
                      children: [
                        AshuButton.quiet(
                          label: 'Full screen',
                          icon: Icons.fullscreen,
                          onPressed: () => _openFullScreen(saved),
                        ),
                        AshuButton.quiet(
                          label: 'Tidy up',
                          icon: Icons.grid_view_outlined,
                          onPressed: () => _tidyUp(saved),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.compact),
                    VisionBoard(
                      items,
                      selectedId: _selected,
                      onSelect: _select,
                      onMove: _move,
                      onPlace: _place,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      // Always in view, however far down the board the item is.
      bottomNavigationBar: selected == null
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.surfaceElevated,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.compact),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSizes.maxBoard,
                    ),
                    child: _Tools(
                      selected,
                      onMove: _move,
                      onPlace: _place,
                      onFront: () =>
                          saveOrSay(context, _board.bringToFront(selected.id)),
                      onEdit: () => editVisionItem(context, selected),
                      onClose: () => _select(null),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// What can be done with the selected item.
class _Tools extends StatelessWidget {
  const _Tools(
    this.item, {
    required this.onMove,
    required this.onPlace,
    required this.onFront,
    required this.onEdit,
    required this.onClose,
  });

  final VisionItem item;
  final ValueChanged<VisionItem> onMove;
  final ValueChanged<VisionItem> onPlace;
  final VoidCallback onFront;
  final VoidCallback onEdit;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          const SizedBox(width: AppSpacing.compact),
          Expanded(
            child: Text(
              item.name,
              style: AppText.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          AshuIconButton(
            icon: Icons.edit_outlined,
            label: 'Edit',
            onPressed: onEdit,
          ),
          AshuIconButton(
            icon: Icons.flip_to_front,
            label: 'Bring to front',
            onPressed: onFront,
          ),
          AshuIconButton(
            icon: Icons.straighten,
            label: 'Straighten',
            onPressed: item.angle == 0
                ? null
                : () => onPlace(item.placed(angle: 0)),
          ),
          AshuIconButton(icon: Icons.close, label: 'Done', onPressed: onClose),
        ],
      ),
      _Adjust(
        label: 'Size',
        value: item.size,
        min: minVisionSize,
        max: maxVisionSize,
        text: (value) => '${(value * 100).round()}%',
        onChanged: (value) => onMove(item.placed(size: value)),
        onDone: (value) => onPlace(item.placed(size: value)),
      ),
      _Adjust(
        label: 'Tilt',
        value: item.angle,
        min: -maxVisionAngle,
        max: maxVisionAngle,
        text: (value) => '${value.round()}°',
        onChanged: (value) => onMove(item.placed(angle: value)),
        onDone: (value) => onPlace(item.placed(angle: value)),
      ),
    ],
  );
}

class _Adjust extends StatelessWidget {
  const _Adjust({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.text,
    required this.onChanged,
    required this.onDone,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final String Function(double value) text;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onDone;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    // The label, the slider and the number share one row.
    maxScaleFactor: 1.3,
    child: Row(
      children: [
        const SizedBox(width: AppSpacing.compact),
        SizedBox(
          width: 40,
          child: ExcludeSemantics(child: Text(label, style: AppText.label)),
        ),
        Expanded(
          child: Semantics(
            label: label,
            child: Slider(
              value: value,
              min: min,
              max: max,
              inactiveColor: AppColors.border,
              semanticFormatterCallback: text,
              onChanged: onChanged,
              onChangeEnd: onDone,
            ),
          ),
        ),
        SizedBox(
          width: 52,
          child: ExcludeSemantics(
            child: Text(
              text(value),
              style: AppText.metadata,
              textAlign: TextAlign.end,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.compact),
      ],
    ),
  );
}

/// Only the board, as large as it fits. Two fingers bring it closer.
class _FullScreen extends StatelessWidget {
  const _FullScreen(this.items);

  final List<VisionItem> items;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              maxScale: 5,
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1 / boardHeight(items),
                  child: VisionBoard(items),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: AppSpacing.compact,
            end: AppSpacing.compact,
            child: Material(
              color: AppColors.surfaceElevated,
              shape: const CircleBorder(),
              child: AshuIconButton(
                icon: Icons.close,
                label: 'Close',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
