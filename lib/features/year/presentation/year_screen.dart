import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/router/destinations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/moment.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../shared/utils/dates.dart';
import 'month_row.dart';
import 'year_providers.dart';

/// How many years ahead can be looked at.
const _yearsAhead = 10;

/// A year on one page: twelve months, what happened, and what is coming.
class YearScreen extends ConsumerStatefulWidget {
  const YearScreen({super.key});

  @override
  ConsumerState<YearScreen> createState() => _YearScreenState();
}

class _YearScreenState extends ConsumerState<YearScreen> {
  /// The chosen year, or null for this one.
  int? _chosen;

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(momentProvider);
    final year = _chosen ?? now.year;
    final value = ref.watch(yearProvider(year));
    final first = value.value?.firstYear ?? year;

    return AshuPage(
      title: 'Year at a glance',
      subtitle: 'Tap a month to see what is in it.',
      leading: AshuButton.quiet(
        label: 'Goals',
        icon: Icons.arrow_back,
        onPressed: () => context.go(Destination.goals.path),
      ),
      children: [
        Row(
          children: [
            AshuIconButton(
              icon: Icons.chevron_left,
              label: 'Year before',
              onPressed: year > first
                  ? () => setState(() => _chosen = year - 1)
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.compact,
              ),
              child: Semantics(
                header: true,
                child: Text('$year', style: AppText.sectionTitle),
              ),
            ),
            AshuIconButton(
              icon: Icons.chevron_right,
              label: 'Year after',
              onPressed: year < now.year + _yearsAhead
                  ? () => setState(() => _chosen = year + 1)
                  : null,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.compact),
        AshuAsync<YearView>(
          value: value,
          what: 'your year',
          onRetry: () => retryYear(ref),
          builder: (view) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AshuCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const DayScale(),
                    for (final (i, month) in view.months.indexed) ...[
                      if (i > 0)
                        const Divider(height: 1, color: AppColors.borderSubtle),
                      MonthRow(
                        month,
                        today: dateOnly(now),
                        onOpen: () => context.go(AppRoutes.month(month.month)),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.standard),
              const YearLegend(),
            ],
          ),
        ),
      ],
    );
  }
}
