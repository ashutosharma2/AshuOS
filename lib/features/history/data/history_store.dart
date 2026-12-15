import 'package:flutter/foundation.dart';
import 'package:sembast/sembast.dart';

import '../../../core/storage/app_database.dart';
import '../../../core/storage/record_dates.dart';
import '../../../shared/models/life_area.dart';
import '../../efforts/data/effort_record.dart';
import '../../goals/data/goal_record.dart';
import '../../habits/data/habit_record.dart';
import '../../tasks/data/task_record.dart';
import '../domain/done_entry.dart';

Map<String, Object?> doneToRecord(DoneEntry entry) => {
  'kind': entry.kind.name,
  'id': entry.id,
  'title': entry.title,
  'at': momentToRecord(entry.at),
  'area': entry.area?.name,
  'goalId': entry.goalId,
  'minutes': entry.minutes,
};

DoneEntry doneFromRecord(Map<String, Object?> record) => DoneEntry(
  kind: DoneKind.values.byName(record['kind']! as String),
  id: record['id']! as String,
  title: record['title']! as String,
  at: momentFromRecord(record['at']),
  area: ifPresent(record['area'] as String?, LifeArea.values.byName),
  goalId: record['goalId'] as String?,
  minutes: record['minutes'] as int?,
);

/// Makes the history match [now]: adds, corrects or removes entries. Things
/// that are not in [now] are left alone, so what was deleted stays counted.
///
/// Call it in the same transaction as the change itself, so the two are
/// always saved together.
Future<void> matchHistory(
  DatabaseClient client,
  Map<String, DoneEntry?> now,
) async {
  for (final MapEntry(:key, value: entry) in now.entries) {
    final record = Stores.history.record(key);
    final saved = await record.get(client);
    if (entry == null) {
      if (saved != null) await record.delete(client);
      continue;
    }
    final next = doneToRecord(entry);
    if (!mapEquals(saved, next)) await record.put(client, next);
  }
}

/// Adds whatever the history is missing. That is everything finished before
/// the history existed, and anything an interrupted save left out.
Future<void> fillHistory(Database database) =>
    database.transaction((transaction) async {
      final goals = await Stores.goals.find(transaction);
      final tasks = await Stores.tasks.find(transaction);
      final efforts = await Stores.efforts.find(transaction);
      final habits = await Stores.habits.find(transaction);
      final goalOfSystem = {
        for (final effort in efforts) effort.key: effort.value['goalId'],
      };
      await matchHistory(transaction, {
        for (final goal in goals)
          ...historyOfGoal(goalFromRecord(goal.key, goal.value)),
        for (final task in tasks)
          ...historyOfTask(taskFromRecord(task.key, task.value)),
        for (final effort in efforts)
          ...historyOfEffort(effortFromRecord(effort.key, effort.value)),
        for (final habit in habits)
          ...historyOfHabit(
            habitFromRecord(habit.key, habit.value),
            goalOfSystem[habit.value['effortId']] as String?,
          ),
      });
    });

/// The history saved on this device.
class LocalHistoryRepository implements HistoryRepository {
  const LocalHistoryRepository(this._database);

  final Database _database;

  @override
  Future<List<DoneEntry>> all() async => [
    for (final record in await Stores.history.find(_database))
      doneFromRecord(record.value),
  ];

  @override
  Future<void> remove(DoneEntry entry) async {
    await Stores.history.record(entry.key).delete(_database);
  }
}
