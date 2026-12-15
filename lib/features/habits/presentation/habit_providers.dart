import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_database.dart';
import '../../../core/utils/clock.dart';
import '../../../shared/utils/dates.dart';
import '../data/local_habit_repository.dart';
import '../domain/habit.dart';

final habitRepositoryProvider = FutureProvider<HabitRepository>(
  (ref) async => LocalHabitRepository(await ref.watch(databaseProvider.future)),
);

final habitsProvider = AsyncNotifierProvider<HabitsNotifier, List<Habit>>(
  HabitsNotifier.new,
);

/// Every habit. The list changes only after a change has been saved, so the
/// screen never shows something that would be gone after a restart.
class HabitsNotifier extends AsyncNotifier<List<Habit>> {
  @override
  Future<List<Habit>> build() async =>
      (await ref.watch(habitRepositoryProvider.future)).all();

  Future<void> add(Habit habit) => _change((repository, habits) async {
    await repository.save(habit);
    return [...habits, habit];
  });

  /// Changes the habit as it is now. Does nothing if it has been removed.
  Future<void> edit(String id, Habit Function(Habit habit) edit) =>
      _change((repository, habits) async {
        final result = [
          for (final habit in habits) habit.id == id ? edit(habit) : habit,
        ];
        for (final habit in result) {
          if (habit.id == id) await repository.save(habit);
        }
        return result;
      });

  /// Ticks or unticks one day. Today is ticked at this moment, and an earlier
  /// day at noon, so it lands on the right day in the history.
  Future<void> tick(String id, DateTime day, {required bool done}) {
    final now = ref.read(clockProvider)();
    final date = dateOnly(day);
    final at = date == dateOnly(now)
        ? now
        : DateTime(date.year, date.month, date.day, 12);
    return edit(
      id,
      (habit) => habit.isDoneOn(day) == done
          ? habit
          : habit.ticked(day, done ? at : null),
    );
  }

  Future<void> remove(String id) => _change((repository, habits) async {
    await repository.delete(id);
    return [
      for (final habit in habits)
        if (habit.id != id) habit,
    ];
  });

  Future<void> _change(
    Future<List<Habit>> Function(HabitRepository repository, List<Habit> habits)
    change,
  ) => ref.read(changeQueueProvider).run(() async {
    final repository = await ref.read(habitRepositoryProvider.future);
    state = AsyncData(await change(repository, await future));
  });
}
