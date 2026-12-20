import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_database.dart';
import '../data/local_measure_repository.dart';
import '../domain/measure.dart';

final measureRepositoryProvider = FutureProvider<MeasureRepository>(
  (ref) async =>
      LocalMeasureRepository(await ref.watch(databaseProvider.future)),
);

final measuresProvider = AsyncNotifierProvider<MeasuresNotifier, List<Measure>>(
  MeasuresNotifier.new,
);

/// Every number that is followed. The list changes only after a change has
/// been saved, so the screen never shows something that would be gone after a
/// restart.
class MeasuresNotifier extends AsyncNotifier<List<Measure>> {
  @override
  Future<List<Measure>> build() async =>
      (await ref.watch(measureRepositoryProvider.future)).all();

  Future<void> add(Measure measure) => _change((repository, measures) async {
    await repository.save(measure);
    return [...measures, measure];
  });

  /// Changes it as it is now. Does nothing if it has been removed.
  Future<void> edit(String id, Measure Function(Measure measure) edit) =>
      _change((repository, measures) async {
        final result = [
          for (final measure in measures)
            measure.id == id ? edit(measure) : measure,
        ];
        for (final measure in result) {
          if (measure.id == id) await repository.save(measure);
        }
        return result;
      });

  Future<void> remove(String id) => _change((repository, measures) async {
    await repository.delete(id);
    return [
      for (final measure in measures)
        if (measure.id != id) measure,
    ];
  });

  Future<void> _change(
    Future<List<Measure>> Function(
      MeasureRepository repository,
      List<Measure> measures,
    )
    change,
  ) => ref.read(changeQueueProvider).run(() async {
    final repository = await ref.read(measureRepositoryProvider.future);
    state = AsyncData(await change(repository, await future));
  });
}
