import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/storage/app_database.dart';
import '../../../core/utils/both.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_chip.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../efforts/domain/effort.dart';
import '../../efforts/presentation/effort_providers.dart';
import '../domain/habit.dart';
import 'habit_card.dart';
import 'habit_form.dart';
import 'habit_grid.dart';
import 'habit_providers.dart';

class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  bool _month = false;

  @override
  Widget build(BuildContext context) => AshuPage(
    title: 'Habits',
    subtitle: 'The things you do again and again.',
    actions: [
      AshuButton.primary(
        label: 'Add habit',
        icon: Icons.add,
        onPressed: () => addHabit(context),
      ),
    ],
    children: [
      AshuAsync<(List<Habit>, List<Effort>)>(
        value: both(ref.watch(habitsProvider), ref.watch(effortsProvider)),
        what: 'your habits',
        onRetry: () {
          reopenDatabase(ref);
          ref
            ..invalidate(habitsProvider)
            ..invalidate(effortsProvider);
        },
        isEmpty: (found) => found.$1.isEmpty,
        empty: const AshuEmptyState(
          icon: Icons.repeat,
          title: 'No habits yet',
          message:
              'Add something you want to do again and again, on the days you '
              'choose. A missed day never counts against you.',
        ),
        builder: (found) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpacing.compact,
              children: [
                for (final (month, label) in [
                  (false, 'This week'),
                  (true, 'Month'),
                ])
                  AshuChip(
                    label: label,
                    selected: _month == month,
                    onSelected: (_) => setState(() => _month = month),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.large),
            if (_month)
              HabitGrid(found.$1)
            else
              for (final habit in byArea(found.$1))
                HabitCard(
                  habit,
                  systemTitle: found.$2
                      .where((effort) => effort.id == habit.effortId)
                      .firstOrNull
                      ?.title,
                ),
          ],
        ),
      ),
    ],
  );
}
