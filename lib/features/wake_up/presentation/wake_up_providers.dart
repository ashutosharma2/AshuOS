import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/app_router.dart';
import '../../../core/router/destinations.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/utils/moment.dart';
import '../../../shared/utils/dates.dart';
import '../../efforts/presentation/effort_providers.dart';
import '../../goals/presentation/goal_providers.dart';
import '../../habits/presentation/habit_providers.dart';
import '../../history/presentation/history_providers.dart';
import '../../plan/domain/day_plan.dart';
import '../../plan/presentation/plan_providers.dart';
import '../../tasks/presentation/task_providers.dart';
import '../data/local_wake_up_repository.dart';
import '../data/plugin_alerts.dart';
import '../domain/wake_up.dart';

final wakeUpRepositoryProvider = FutureProvider<WakeUpRepository>(
  (ref) async =>
      LocalWakeUpRepository(await ref.watch(databaseProvider.future)),
);

final deviceAlertsProvider = Provider<DeviceAlerts>(
  (ref) => PluginAlerts(
    onOpened: () => ref.read(routerProvider).go(Destination.home.path),
  ),
);

final wakeUpSettingsProvider =
    AsyncNotifierProvider<WakeUpSettingsNotifier, WakeUpSettings>(
      WakeUpSettingsNotifier.new,
    );

class WakeUpSettingsNotifier extends AsyncNotifier<WakeUpSettings> {
  @override
  Future<WakeUpSettings> build() async =>
      (await ref.watch(wakeUpRepositoryProvider.future)).settings();

  Future<void> change(WakeUpSettings Function(WakeUpSettings now) change) =>
      ref.read(changeQueueProvider).run(() async {
        final next = change(await future);
        await (await ref.read(wakeUpRepositoryProvider.future)).save(next);
        state = AsyncData(next);
      });

  /// Asks the device for permission, then switches it on. If the answer is no,
  /// it still goes on, and its page says what to do about that.
  Future<void> switchOn() async {
    await ref.read(deviceAlertsProvider).askPermission();
    ref.invalidate(alertsAllowedProvider);
    await change((now) => now.copyWith(isOn: true));
  }
}

/// Whether the device lets AshuOS send notifications. Looked at again each
/// time the app comes to the front, because it can change in the settings.
final alertsAllowedProvider = FutureProvider<bool>((ref) {
  ref.watch(momentProvider);
  return ref.watch(deviceAlertsProvider).isAllowed();
});

/// What the coming mornings will say, as things stand now.
final wakeUpMessagesProvider = FutureProvider<List<WakeUpMessage>>((ref) async {
  final now = ref.watch(momentProvider);
  final settingsLater = ref.watch(wakeUpSettingsProvider.future);
  final tasksLater = ref.watch(tasksProvider.future);
  final goalsLater = ref.watch(goalsProvider.future);
  final effortsLater = ref.watch(effortsProvider.future);
  final habitsLater = ref.watch(habitsProvider.future);
  final historyLater = ref.watch(historyProvider.future);
  final skippedLater = ref.watch(skipsProvider.future);

  final settings = await settingsLater;
  final tasks = await tasksLater;
  final goals = await goalsLater;
  final efforts = await effortsLater;
  final habits = await habitsLater;
  final history = await historyLater;
  final skipped = await skippedLater;

  return [
    for (final morning in comingMornings(settings, now))
      ?messageFor(
        DayPlan(
          tasks: tasks,
          goals: goals,
          efforts: efforts,
          habits: habits,
          history: history,
          // A skip is for its own day only.
          skipped: dateOnly(morning) == dateOnly(now) ? skipped : const {},
          now: morning,
        ),
        morning,
        showDetails: settings.showDetails,
      ),
  ];
});

/// Keeps the device's prepared notifications the same as the plan. The app
/// listens to this from the start, whichever screen is open.
final wakeUpSyncProvider = AsyncNotifierProvider<WakeUpSync, void>(
  WakeUpSync.new,
);

class WakeUpSync extends AsyncNotifier<void> {
  @override
  Future<void> build() async {
    final alerts = ref.watch(deviceAlertsProvider);
    if (!alerts.isSupported) return;
    final allowedLater = ref.watch(alertsAllowedProvider.future);
    final settingsLater = ref.watch(wakeUpSettingsProvider.future);
    final messagesLater = ref.watch(wakeUpMessagesProvider.future);
    final isOn = (await settingsLater).isOn && await allowedLater;
    final messages = isOn ? await messagesLater : const <WakeUpMessage>[];
    await ref.read(_preparedProvider).match(alerts, messages);
  }
}

final _preparedProvider = Provider<_Prepared>((ref) => _Prepared());

/// Remembers what was prepared, so the device is only bothered by a change.
class _Prepared {
  final _queue = ChangeQueue();
  List<WakeUpMessage>? _last;

  Future<void> match(DeviceAlerts alerts, List<WakeUpMessage> messages) =>
      _queue.run(() async {
        if (listEquals(_last, messages)) return;
        // Forgotten first: if this fails, the next change tries again.
        _last = null;
        await alerts.prepare(messages);
        _last = messages;
      });
}
