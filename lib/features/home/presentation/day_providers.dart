import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/clock.dart';
import '../../../shared/utils/dates.dart';
import '../data/sample_day_repository.dart';
import '../domain/day.dart';

final dayRepositoryProvider = Provider<DayRepository>(
  (ref) => const SampleDayRepository(),
);

final todayProvider = AsyncNotifierProvider<TodayNotifier, DayPlan>(
  TodayNotifier.new,
);

class TodayNotifier extends AsyncNotifier<DayPlan> {
  @override
  Future<DayPlan> build() => ref
      .watch(dayRepositoryProvider)
      .planFor(dateOnly(ref.watch(clockProvider)()));

  /// Ticks or unticks a task. Kept only while the app is open, because
  /// nothing is saved yet.
  void toggle(String id) {
    final plan = state.value;
    if (plan != null) state = AsyncData(plan.withTaskToggled(id));
  }
}
