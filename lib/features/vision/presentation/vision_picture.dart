import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../domain/vision_item.dart';
import 'vision_providers.dart';

/// A photo with a paper edge, or a paper note, [width] wide.
///
/// Everything on it grows and shrinks with the board, like a print would, so
/// its text does not follow the device's text size. The same words can be
/// read in full size when the item is opened.
class VisionPicture extends StatelessWidget {
  const VisionPicture(this.item, {required this.width, super.key});

  final VisionItem item;
  final double width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: width * item.height / item.size,
    padding: EdgeInsets.all(width * (item.isPhoto ? 0.025 : 0.08)),
    decoration: const BoxDecoration(
      color: AppColors.paper,
      boxShadow: [
        BoxShadow(color: AppColors.background, blurRadius: 8, spreadRadius: -2),
      ],
    ),
    child: item.isPhoto
        ? VisionPhoto(item, width: width)
        : _Words(item.words, width: width),
  );
}

class _Words extends StatelessWidget {
  const _Words(this.words, {required this.width});

  final String words;
  final double width;

  @override
  Widget build(BuildContext context) {
    final share = switch (words.length) {
      <= 24 => 0.13,
      <= 70 => 0.09,
      _ => 0.066,
    };
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: width * 0.84,
        child: Text(
          words,
          textAlign: TextAlign.center,
          textScaler: TextScaler.noScaling,
          style: AppText.sectionTitle.copyWith(
            fontSize: width * share,
            color: AppColors.paperInk,
          ),
        ),
      ),
    );
  }
}

/// The photo itself, filling the room it is given.
class VisionPhoto extends ConsumerWidget {
  const VisionPhoto(this.item, {required this.width, super.key});

  final VisionItem item;

  /// How wide it is shown, so no more of it is kept in memory than needed.
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = ref.watch(photoProvider(item.id));
    return switch (photo) {
      AsyncValue(:final value?) => Image.memory(
        value,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        // In steps, so resizing does not read the photo again every frame.
        cacheWidth:
            ((width * MediaQuery.devicePixelRatioOf(context)) / 400).ceil() *
            400,
        errorBuilder: (_, _, _) => const _Missing(),
      ),
      AsyncValue(isLoading: true) => const ColoredBox(
        color: AppColors.surfaceElevated,
      ),
      _ => const _Missing(),
    };
  }
}

class _Missing extends StatelessWidget {
  const _Missing();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.surfaceElevated,
    child: Center(
      child: Icon(
        Icons.broken_image_outlined,
        color: AppColors.textSecondary,
        semanticLabel: 'This photo is missing',
      ),
    ),
  );
}
