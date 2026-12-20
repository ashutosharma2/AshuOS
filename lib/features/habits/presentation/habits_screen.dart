import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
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
import '../../numbers/presentation/number_form.dart';
import '../../numbers/presentation/number_list.dart';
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

/// What the page shows.
enum _View {
  week('This week'),
  month('Month'),
  numbers('Numbers');

  const _View(this.label);

  final String label;
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  _View _view = _View.week;

  Future<void> _addNumber() async {
    final id = await addNumber(context);
    if (id != null && mounted) context.go(AppRoutes.number(id));
  }

  @override
  Widget build(BuildContext context) => AshuPage(
    title: 'Habits',
    subtitle: 'The things you do again and again.',
    actions: [
      _view == _View.numbers
          ? AshuButton.primary(
              label: 'Add number',
              icon: Icons.add,
              onPressed: _addNumber,
            )
          : AshuButton.primary(
              label: 'Add habit',
              icon: Icons.add,
              onPressed: () => addHabit(context),
            ),
    ],
    children: [
      Wrap(
        spacing: AppSpacing.compact,
        runSpacing: AppSpacing.compact,
        children: [
          for (final view in _View.values)
            AshuChip(
              label: view.label,
              selected: _view == view,
              onSelected: (_) => setState(() => _view = view),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.large),
      if (_view == _View.numbers)
        const NumberList()
      else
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
          builder: (found) => _view == _View.month
              ? HabitGrid(found.$1)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
