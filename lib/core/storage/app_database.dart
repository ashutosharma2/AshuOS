import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sembast/sembast.dart';

import '../../features/history/data/history_store.dart';
import 'open_database_web.dart' if (dart.library.io) 'open_database_io.dart';

/// Where everything is saved on this device (ADR-005).
final databaseProvider = FutureProvider<Database>((ref) async {
  final database = await openAppDatabase();
  ref.onDispose(database.close);
  await fillHistory(database);
  return database;
});

/// Opens the database again, but only if opening it is what failed.
void reopenDatabase(WidgetRef ref) {
  if (ref.read(databaseProvider.exists) &&
      ref.read(databaseProvider).hasError) {
    ref.invalidate(databaseProvider);
  }
}

/// Raised by one whenever saved records have to be converted. A new field that
/// older records can do without needs no conversion.
const databaseVersion = 1;

/// Never throws saved data away. The default mode replaces a damaged database
/// with an empty one. This mode refuses to open it instead.
final openMode = DatabaseMode.create;

/// The saved records, by kind.
abstract final class Stores {
  static final goals = stringMapStoreFactory.store('goals');
  static final tasks = stringMapStoreFactory.store('tasks');

  /// Projects and systems (ADR-007).
  static final efforts = stringMapStoreFactory.store('efforts');

  /// What is done again and again, and the days it was done (ADR-011).
  static final habits = stringMapStoreFactory.store('habits');

  /// What is on the vision board (ADR-012). The photos are kept beside it.
  static final vision = stringMapStoreFactory.store('vision');

  /// What each month is about (ADR-012).
  static final months = stringMapStoreFactory.store('months');

  /// Numbers followed over time, with their values (ADR-013).
  static final numbers = stringMapStoreFactory.store('numbers');

  /// Choices about how the app behaves, one record each.
  static final settings = stringMapStoreFactory.store('settings');

  /// Suggestions turned down today (ADR-008).
  static final skips = stringMapStoreFactory.store('skips');

  /// What was finished, and when (ADR-006).
  static final history = stringMapStoreFactory.store('history');
}

final changeQueueProvider = Provider<ChangeQueue>((ref) => ChangeQueue());

/// Runs changes one at a time, so a quick second change never overwrites the
/// first.
class ChangeQueue {
  Future<void> _last = Future.value();

  Future<T> run<T>(Future<T> Function() change) {
    final result = _last.then((_) => change());
    // A change that fails must not stop the ones behind it. Its own caller
    // still gets the error.
    _last = result.then<void>((_) {}, onError: (_) {});
    return result;
  }
}
