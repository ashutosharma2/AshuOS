import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/moment.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../goals/presentation/goal_providers.dart';
import '../domain/vision_item.dart';
import 'vision_picture.dart';
import 'vision_providers.dart';

/// One thing from the vision board each day, to remember what the work is for.
/// Shows nothing while the board is empty.
class VisionOfTheDay extends ConsumerWidget {
  const VisionOfTheDay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = itemOfTheDay(
      ref.watch(visionProvider).value ?? const [],
      ref.watch(momentProvider),
    );
    if (item == null) return const SizedBox.shrink();
    final goal = ref
        .watch(goalsProvider)
        .value
        ?.where((goal) => goal.id == item.goalId)
        .firstOrNull;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AshuSectionHeader(
            title: 'What it is for',
            action: AshuButton.quiet(
              label: 'Vision board',
              onPressed: () => context.go(AppRoutes.vision),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSizes.maxReading),
              child: AshuCard(
                padding: EdgeInsets.zero,
                onTap: () => context.go(
                  goal == null ? AppRoutes.vision : AppRoutes.goal(goal.id),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (item.isPhoto)
                      Semantics(
                        image: true,
                        label: item.words.isEmpty ? item.name : null,
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: VisionPhoto(item, width: AppSizes.maxReading),
                        ),
                      ),
                    if (item.words.isNotEmpty || goal != null)
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.standard),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpacing.micro,
                          children: [
                            if (item.words.isNotEmpty)
                              Text(
                                item.words,
                                style: item.isPhoto
                                    ? AppText.cardTitle
                                    : AppText.sectionTitle,
                              ),
                            if (goal != null)
                              Text(
                                'For “${goal.title}”',
                                style: AppText.secondary,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const _photoWidth = 150.0;

/// What on the vision board belongs to this goal. Shows nothing when there is
/// none.
class GoalInspiration extends ConsumerWidget {
  const GoalInspiration(this.goalId, {super.key});

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = [
      for (final item
          in ref.watch(visionProvider).value ?? const <VisionItem>[])
        if (item.goalId == goalId) item,
    ];
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.small,
        children: [
          AshuSectionHeader(
            title: 'What it is for',
            action: AshuButton.quiet(
              label: 'Vision board',
              onPressed: () => context.go(AppRoutes.vision),
            ),
          ),
          for (final note in items)
            if (!note.isPhoto) Text('“${note.words}”', style: AppText.body),
          Wrap(
            spacing: AppSpacing.standard,
            runSpacing: AppSpacing.standard,
            children: [
              for (final photo in items)
                if (photo.isPhoto)
                  SizedBox(
                    width: _photoWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.compact,
                      children: [
                        Semantics(
                          image: true,
                          label: photo.words.isEmpty ? photo.name : null,
                          child: VisionPicture(photo, width: _photoWidth),
                        ),
                        if (photo.words.isNotEmpty)
                          Text(photo.words, style: AppText.metadata),
                      ],
                    ),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}
