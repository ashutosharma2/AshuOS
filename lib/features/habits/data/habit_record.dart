import '../../../core/storage/record_dates.dart';
import '../../../shared/models/life_area.dart';
import '../domain/habit.dart';

Map<String, Object?> habitToRecord(Habit habit) => {
  'title': habit.title,
  'area': habit.area.name,
  'days': habit.days.toList()..sort(),
  'effortId': habit.effortId,
  'minutes': habit.minutes,
  'steps': habit.steps,
  'smallVersion': habit.smallVersion,
  'createdAt': momentToRecord(habit.createdAt),
  'doneOn': {
    for (final MapEntry(key: day, value: at) in habit.doneOn.entries)
      dayToRecord(day): momentToRecord(at),
  },
};

Habit habitFromRecord(String id, Map<String, Object?> record) => Habit(
  id: id,
  title: record['title']! as String,
  area: LifeArea.values.byName(record['area']! as String),
  days: (record['days']! as List).cast<int>(),
  effortId: record['effortId'] as String?,
  minutes: record['minutes'] as int?,
  steps: [...(record['steps']! as List).cast<String>()],
  smallVersion: record['smallVersion']! as String,
  createdAt: momentFromRecord(record['createdAt']),
  doneOn: {
    for (final MapEntry(key: day, value: at)
        in (record['doneOn']! as Map).entries)
      dayFromRecord(day): momentFromRecord(at),
  },
);
