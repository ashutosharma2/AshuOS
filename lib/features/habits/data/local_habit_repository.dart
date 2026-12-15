import 'package:sembast/sembast.dart';

import '../../../core/storage/app_database.dart';
import '../../history/data/history_store.dart';
import '../../history/domain/done_entry.dart';
import '../domain/habit.dart';
import 'habit_record.dart';

/// Habits saved on this device.
class LocalHabitRepository implements HabitRepository {
  const LocalHabitRepository(this._database);

  final Database _database;

  @override
  Future<List<Habit>> all() async {
    final found = await Stores.habits.find(_database);
    return [
      for (final record in found) habitFromRecord(record.key, record.value),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<void> save(Habit habit) =>
      _database.transaction((transaction) => putHabit(transaction, habit));

  @override
  Future<void> delete(String id) async {
    await Stores.habits.record(id).delete(_database);
  }
}

/// Saves a habit together with its days in the history.
Future<void> putHabit(Transaction transaction, Habit habit) async {
  final record = Stores.habits.record(habit.id);
  final before = await record.get(transaction);
  await record.put(transaction, habitToRecord(habit));
  final effortId = habit.effortId;
  final system = effortId == null
      ? null
      : await Stores.efforts.record(effortId).get(transaction);
  await matchHistory(transaction, {
    // A day that was unticked loses its place.
    if (before != null)
      for (final day in habitFromRecord(habit.id, before).doneOn.keys)
        habitDayKey(habit.id, day): null,
    ...historyOfHabit(habit, system?['goalId'] as String?),
  });
}

/// A system's habits, read inside a change.
Future<List<Habit>> habitsIn(Transaction transaction, String effortId) async {
  final found = await Stores.habits.find(
    transaction,
    finder: Finder(filter: Filter.equals('effortId', effortId)),
  );
  return [
    for (final record in found) habitFromRecord(record.key, record.value),
  ];
}
