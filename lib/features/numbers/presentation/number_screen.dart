import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/destinations.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/moment.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_chip.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/utils/dates.dart';
import '../../../shared/utils/day_text.dart';
import '../domain/measure.dart';
import 'number_chart.dart';
import 'number_form.dart';
import 'number_providers.dart';
import 'number_text.dart';

/// One number over time.
class NumberScreen extends ConsumerWidget {
  const NumberScreen({required this.measureId, super.key});

  final String measureId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(measuresProvider);
    final measure = value.value
        ?.where((measure) => measure.id == measureId)
        .firstOrNull;

    return AshuPage(
      title: measure?.title ?? 'Number',
      leading: AshuButton.quiet(
        label: 'Habits',
        icon: Icons.arrow_back,
        onPressed: () => context.go(Destination.habits.path),
      ),
      actions: [
        if (measure != null) ...[
          AshuButton.primary(
            label: 'Add value',
            icon: Icons.add,
            onPressed: () => writeValue(context, measure),
          ),
          AshuButton.secondary(
            label: 'Edit number',
            onPressed: () async {
              final change = await editNumber(context, measure);
              if (change == NumberChange.deleted && context.mounted) {
                context.go(Destination.habits.path);
              }
            },
          ),
        ],
      ],
      children: [
        AshuAsync<List<Measure>>(
          value: value,
          what: 'this number',
          onRetry: () {
            reopenDatabase(ref);
            ref.invalidate(measuresProvider);
          },
          builder: (_) => measure == null
              ? const AshuEmptyState(
                  icon: Icons.show_chart,
                  title: 'This number is not here',
                  message: 'It may have been removed. Go back to your habits.',
                )
              : measure.latest == null
              ? const AshuEmptyState(
                  icon: Icons.show_chart,
                  title: 'Nothing written down yet',
                  message:
                      'Add the first value. The graph starts with the second.',
                )
              : _Detail(measure, latest: measure.latest!),
        ),
      ],
    );
  }
}

/// How far back the graph looks. Null is everything.
const _ranges = [(30, '30 days'), (90, '90 days'), (null, 'All')];

/// How many values are listed at first.
const _step = 14;

class _Detail extends ConsumerStatefulWidget {
  const _Detail(this.measure, {required this.latest});

  final Measure measure;
  final DayValue latest;

  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  int? _days = 30;
  int _listed = _step;

  @override
  Widget build(BuildContext context) {
    final measure = widget.measure;
    final now = ref.watch(momentProvider);
    final today = dateOnly(now);
    final entries = measure.entries;
    final toTarget = measure.toTarget;
    final days = _days;
    String say(double value) => measuredText(context, measure, value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: AppSpacing.small,
          children: [
            Text(
              say(widget.latest.value),
              style: AppText.metric.copyWith(fontFeatures: const []),
            ),
            Text(
              dayText(context, widget.latest.day, now),
              style: AppText.secondary,
            ),
          ],
        ),
        if (changeText(context, measure) case final change?)
          Text(change, style: AppText.secondary),
        if (toTarget != null)
          Text(
            toTarget == 0
                ? 'At your target of ${say(measure.target!)}'
                : '${say(toTarget)} to your target of '
                      '${say(measure.target!)}',
            style: AppText.secondary,
          ),
        const SizedBox(height: AppSpacing.large),
        if (entries.length < 2)
          const Text(
            'Add a value on another day to see the graph.',
            style: AppText.secondary,
          )
        else ...[
          Wrap(
            spacing: AppSpacing.compact,
            children: [
              for (final (range, label) in _ranges)
                AshuChip(
                  label: label,
                  selected: _days == range,
                  onSelected: (_) => setState(() => _days = range),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.standard),
          AshuCard(
            padding: const EdgeInsets.all(AppSpacing.standard),
            child: NumberChart(
              measure,
              from: days == null ? entries.first.day : addDays(today, 1 - days),
              to: today,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.section),
        const AshuSectionHeader(title: 'Values'),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            // Close enough together to read a day and its value as one.
            constraints: const BoxConstraints(maxWidth: AppSizes.maxReading),
            child: AshuCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (i, entry)
                      in entries.reversed.take(_listed).indexed) ...[
                    if (i > 0)
                      const Divider(height: 1, color: AppColors.borderSubtle),
                    InkWell(
                      onTap: () => writeValue(context, measure, day: entry.day),
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight: AppSizes.touchTarget,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.standard,
                          vertical: AppSpacing.small,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                dayText(context, entry.day, now),
                                style: AppText.secondary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.small),
                            Expanded(
                              child: Text(
                                say(entry.value),
                                style: AppText.label.copyWith(
                                  fontFeatures: AppText.tabular,
                                ),
                                textAlign: TextAlign.end,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (entries.length > _listed)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AshuButton.quiet(
              label: 'Show earlier values',
              onPressed: () => setState(() => _listed += _step),
            ),
          ),
      ],
    );
  }
}
