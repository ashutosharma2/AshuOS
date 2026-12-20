import 'package:sembast/sembast.dart';

import '../../../core/storage/app_database.dart';
import '../../../core/storage/record_dates.dart';
import '../domain/day_plan.dart';

/// Skipped suggestions, saved on this device: one record for the day.
class LocalSkipRepository implements SkipRepository {
  const LocalSkipRepository(this._database);

  final Database _database;

  @override
  Future<Set<String>> skippedOn(DateTime day) => _read(_database, day);

  Future<Set<String>> _read(DatabaseClient client, DateTime day) async {
    final record = await Stores.skips.record(dayToRecord(day)).get(client);
    return {...?(record?['keys'] as List?)?.cast<String>()};
  }

  @override
  Future<void> skip(DateTime day, String key) =>
      _change(day, (keys) => {...keys, key});

  @override
  Future<void> unskip(DateTime day, String key) =>
      _change(day, (keys) => keys.difference({key}));

  Future<void> _change(
    DateTime day,
    Set<String> Function(Set<String> keys) change,
  ) => _database.transaction((transaction) async {
    final keys = await _read(transaction, day);
    await Stores.skips.delete(transaction);
    await Stores.skips.record(dayToRecord(day)).put(transaction, {
      'keys': [...change(keys)],
    });
  });
}
