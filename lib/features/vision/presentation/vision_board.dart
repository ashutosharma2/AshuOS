import 'dart:math';

import 'package:flutter/gestures.dart' show DeviceGestureSettings;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/vision_item.dart';
import 'vision_picture.dart';

/// The board, as wide as the room it is given. Without [onSelect] it is only
/// there to look at.
class VisionBoard extends StatefulWidget {
  const VisionBoard(
    this.items, {
    this.selectedId,
    this.onSelect,
    this.onMove,
    this.onPlace,
    super.key,
  });

  final List<VisionItem> items;
  final String? selectedId;

  /// Called with null when the empty board is tapped.
  final ValueChanged<String?>? onSelect;

  /// Called all the time while the selected item moves.
  final ValueChanged<VisionItem>? onMove;

  /// Called once it has been let go.
  final ValueChanged<VisionItem>? onPlace;

  @override
  State<VisionBoard> createState() => _VisionBoardState();
}

class _VisionBoardState extends State<VisionBoard> {
  /// The item and the finger as they were when the gesture began.
  VisionItem? _from;
  Offset _start = Offset.zero;

  /// The latest place of an item that has moved since the last frame, so a
  /// quick second step starts from there.
  VisionItem? _latest;

  @override
  void didUpdateWidget(VisionBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _latest = null;
  }

  VisionItem _now(VisionItem item) => _latest?.id == item.id ? _latest! : item;

  void _follow(ScaleUpdateDetails details, double width) {
    final from = _from!;
    final by = (details.focalPoint - _start) / width;
    final moved = from.placed(
      x: from.x + by.dx,
      y: from.y + by.dy,
      size: from.size * details.scale,
      angle: from.angle + details.rotation * 180 / pi,
    );
    _latest = moved;
    widget.onMove?.call(moved);
  }

  void _nudge(VisionItem item, double x, double y) {
    final from = _now(item);
    final moved = from.placed(x: from.x + x, y: from.y + y);
    _latest = moved;
    widget.onPlace?.call(moved);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) {
      final width = room.maxWidth;
      final onSelect = widget.onSelect;
      return SizedBox(
        width: width,
        height: width * boardHeight(widget.items),
        child: ClipRRect(
          borderRadius: AppRadii.card,
          child: ColoredBox(
            color: AppColors.surfaceSecondary,
            child: Stack(
              children: [
                if (onSelect != null)
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      excludeFromSemantics: true,
                      onTap: () => onSelect(null),
                    ),
                  ),
                for (final item in byLayer(widget.items))
                  Positioned(
                    key: ValueKey(item.id),
                    left: (item.x - item.size / 2) * width,
                    top: (item.y - item.height / 2) * width,
                    child: Transform.rotate(
                      angle: item.angle * pi / 180,
                      child: _piece(item, width),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _piece(VisionItem item, double width) {
    final selected = item.id == widget.selectedId;
    final picture = VisionPicture(item, width: item.size * width);
    final onSelect = widget.onSelect;
    if (onSelect == null) {
      return Semantics(
        image: item.isPhoto,
        label: item.name,
        excludeSemantics: true,
        child: picture,
      );
    }

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: '${item.name}, ${item.isPhoto ? 'photo' : 'note'}',
      excludeSemantics: true,
      onTap: () => onSelect(item.id),
      customSemanticsActions: {
        for (final (name, _, x, y) in _steps)
          CustomSemanticsAction(label: name): () => _nudge(item, x, y),
      },
      child: MediaQuery(
        // A selected item has to win from the page, which would scroll.
        data: MediaQuery.of(
          context,
        ).copyWith(gestureSettings: const DeviceGestureSettings(touchSlop: 2)),
        child: GestureDetector(
          onTap: () => onSelect(item.id),
          onScaleStart: !selected
              ? null
              : (details) {
                  _from = _now(item);
                  _start = details.focalPoint;
                },
          onScaleUpdate: !selected
              ? null
              : (details) => _follow(details, width),
          onScaleEnd: !selected
              ? null
              : (_) => widget.onPlace?.call(_now(item)),
          child: Focus(
            onKeyEvent: (_, event) {
              if (event is KeyUpEvent) return KeyEventResult.ignored;
              final key = event.logicalKey;
              if (key == LogicalKeyboardKey.enter ||
                  key == LogicalKeyboardKey.space) {
                onSelect(selected ? null : item.id);
                return KeyEventResult.handled;
              }
              for (final (_, arrow, x, y) in _steps) {
                if (selected && key == arrow) {
                  _nudge(item, x, y);
                  return KeyEventResult.handled;
                }
              }
              return KeyEventResult.ignored;
            },
            child: Builder(
              builder: (context) => DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: selected || Focus.of(context).hasFocus
                      ? Border.all(
                          color: selected
                              ? AppColors.accent
                              : AppColors.accentMuted,
                          width: 3,
                        )
                      : null,
                ),
                child: picture,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Moving without dragging, for a keyboard or a screen reader.
const _steps = [
  ('Move left', LogicalKeyboardKey.arrowLeft, -0.02, 0.0),
  ('Move right', LogicalKeyboardKey.arrowRight, 0.02, 0.0),
  ('Move up', LogicalKeyboardKey.arrowUp, 0.0, -0.02),
  ('Move down', LogicalKeyboardKey.arrowDown, 0.0, 0.02),
];
