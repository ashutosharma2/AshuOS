import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/moment.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/utils/dates.dart';
import '../../../shared/utils/day_text.dart';
import '../domain/measure.dart';
import 'number_form.dart';
import 'number_providers.dart';
import 'number_text.dart';

/// Every number that is followed.
class NumberList extends ConsumerWidget {
  const NumberList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AshuAsync<List<Measure>>(
    value: ref.watch(measuresProvider),
    what: 'your numbers',
    onRetry: () {
      reopenDatabase(ref);
      ref.invalidate(measuresProvider);
    },
    isEmpty: (measures) => measures.isEmpty,
    empty: const AshuEmptyState(
      icon: Icons.show_chart,
      title: 'No numbers yet',
      message:
          'Follow something you can measure, such as your weight or the '
          'pages you read, and see how it moves over time.',
    ),
    builder: _Cards.new,
  );
}

/// The numbers that belong to a goal. Shows nothing when there are none.
class GoalNumbers extends ConsumerWidget {
  const GoalNumbers(this.goalId, {super.key});

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final own = [
      for (final measure
          in ref.watch(measuresProvider).value ?? const <Measure>[])
        if (measure.goalId == goalId) measure,
    ];
    if (own.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AshuSectionHeader(title: 'Numbers'),
          _Cards(own),
        ],
      ),
    );
  }
}

class _Cards extends StatelessWidget {
  const _Cards(this.measures);

  final List<Measure> measures;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.small,
    children: [for (final measure in measures) _NumberCard(measure)],
  );
}

class _NumberCard extends ConsumerWidget {
  const _NumberCard(this.measure);

  final Measure measure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(momentProvider);
    final latest = measure.latest;
    final toTarget = measure.toTarget;
    final notes = [
      ?changeText(context, measure),
      if (toTarget != null)
        toTarget == 0
            ? 'At your target'
            : '${measuredText(context, measure, toTarget)} to your target',
    ];

    return AshuCard(
      onTap: () => context.go(AppRoutes.number(measure.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(measure.title, style: AppText.cardTitle),
          const SizedBox(height: AppSpacing.micro),
          if (latest == null)
            const Text('Nothing written down yet', style: AppText.secondary)
          else ...[
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: AppSpacing.compact,
              children: [
                Text(
                  measuredText(context, measure, latest.value),
                  style: AppText.sectionTitle,
                ),
                Text(
                  dayText(context, latest.day, now),
                  style: AppText.secondary,
                ),
              ],
            ),
            if (notes.isNotEmpty)
              Text(notes.join('. '), style: AppText.secondary),
          ],
          if (!measure.values.containsKey(dateOnly(now))) ...[
            const SizedBox(height: AppSpacing.small),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AshuButton.secondary(
                label: 'Add today’s value',
                onPressed: () => writeValue(context, measure),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
