import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_database.dart';
import '../../../core/utils/moment.dart';
import '../../efforts/presentation/effort_providers.dart';
import '../../goals/presentation/goal_providers.dart';
import '../../history/presentation/history_providers.dart';
import '../../tasks/presentation/task_providers.dart';
import '../data/local_theme_repository.dart';
import '../domain/month_view.dart';

final themeRepositoryProvider = FutureProvider<ThemeRepository>(
  (ref) async => LocalThemeRepository(await ref.watch(databaseProvider.future)),
);

final themesProvider =
    AsyncNotifierProvider<ThemesNotifier, Map<String, String>>(
      ThemesNotifier.new,
    );

/// What each month is about, by [monthKey].
class ThemesNotifier extends AsyncNotifier<Map<String, String>> {
  @override
  Future<Map<String, String>> build() async =>
      (await ref.watch(themeRepositoryProvider.future)).all();

  Future<void> save(DateTime month, String theme) =>
      ref.read(changeQueueProvider).run(() async {
        final repository = await ref.read(themeRepositoryProvider.future);
        await repository.save(month, theme);
        state = AsyncData(await repository.all());
      });
}

/// The twelve months of a year, and the first year worth looking back to.
typedef YearView = ({List<MonthView> months, int firstYear});

/// A year, worked out again whenever anything it is made from changes.
final yearProvider = FutureProvider.autoDispose.family<YearView, int>((
  ref,
  year,
) async {
  final now = ref.watch(momentProvider);
  final tasksLater = ref.watch(tasksProvider.future);
  final goalsLater = ref.watch(goalsProvider.future);
  final effortsLater = ref.watch(effortsProvider.future);
  final historyLater = ref.watch(historyProvider.future);
  final themesLater = ref.watch(themesProvider.future);
  final tasks = await tasksLater;
  final goals = await goalsLater;
  final efforts = await effortsLater;
  final history = await historyLater;
  final themes = await themesLater;
  return (
    months: [
      for (var month = 1; month <= 12; month++)
        MonthView(
          DateTime(year, month),
          tasks: tasks,
          goals: goals,
          efforts: efforts,
          history: history,
          themes: themes,
          now: now,
        ),
    ],
    firstYear: firstYear(
      goals: goals,
      efforts: efforts,
      history: history,
      now: now,
    ),
  );
});

/// Reads everything a year is made from again, after an error.
void retryYear(WidgetRef ref) {
  reopenDatabase(ref);
  ref
    ..invalidate(tasksProvider)
    ..invalidate(goalsProvider)
    ..invalidate(effortsProvider)
    ..invalidate(historyProvider)
    ..invalidate(themesProvider)
    ..invalidate(yearProvider);
}
