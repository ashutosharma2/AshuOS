import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_database.dart';
import '../../habits/presentation/habit_providers.dart';
import '../../tasks/presentation/task_providers.dart';
import '../data/local_effort_repository.dart';
import '../domain/effort.dart';

final effortRepositoryProvider = FutureProvider<EffortRepository>(
  (ref) async =>
      LocalEffortRepository(await ref.watch(databaseProvider.future)),
);

final effortsProvider = AsyncNotifierProvider<EffortsNotifier, List<Effort>>(
  EffortsNotifier.new,
);

/// Every project and system. The list changes only after a change has been
/// saved, so the screen never shows something that would be gone after a
/// restart.
class EffortsNotifier extends AsyncNotifier<List<Effort>> {
  @override
  Future<List<Effort>> build() async =>
      (await ref.watch(effortRepositoryProvider.future)).all();

  Future<void> add(Effort effort) => _change((repository, efforts) async {
    await repository.save(effort);
    return [...efforts, effort];
  });

  /// Changes it as it is now. Does nothing if it has been removed.
  Future<void> edit(String id, Effort Function(Effort effort) edit) async {
    await _change((repository, efforts) async {
      final result = [
        for (final effort in efforts) effort.id == id ? edit(effort) : effort,
      ];
      for (final effort in result) {
        if (effort.id == id) await repository.save(effort);
      }
      return result;
    });
    // Its tasks may have followed it to another goal.
    ref.invalidate(tasksProvider);
  }

  Future<void> remove(String id) async {
    await _change((repository, efforts) async {
      await repository.delete(id);
      return [
        for (final effort in efforts)
          if (effort.id != id) effort,
      ];
    });
    // Its tasks have just lost their link to it, and its habits are gone.
    ref
      ..invalidate(tasksProvider)
      ..invalidate(habitsProvider);
  }

  Future<void> _change(
    Future<List<Effort>> Function(
      EffortRepository repository,
      List<Effort> efforts,
    )
    change,
  ) => ref.read(changeQueueProvider).run(() async {
    final repository = await ref.read(effortRepositoryProvider.future);
    state = AsyncData(await change(repository, await future));
  });
}
