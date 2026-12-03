import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/clock.dart';
import '../data/sample_habit_repository.dart';
import '../domain/habit.dart';

final habitRepositoryProvider = Provider<HabitRepository>(
  (ref) => SampleHabitRepository(ref.watch(clockProvider)()),
);

final habitsProvider = AsyncNotifierProvider<HabitsNotifier, List<Habit>>(
  HabitsNotifier.new,
);

class HabitsNotifier extends AsyncNotifier<List<Habit>> {
  @override
  Future<List<Habit>> build() => ref.watch(habitRepositoryProvider).all();

  /// Marks a day done or not done. Kept only while the app is open, because
  /// nothing is saved yet.
  void toggle(String id, DateTime day) {
    final habits = state.value;
    if (habits == null) return;
    state = AsyncData([
      for (final habit in habits) habit.id == id ? habit.toggledOn(day) : habit,
    ]);
  }
}
