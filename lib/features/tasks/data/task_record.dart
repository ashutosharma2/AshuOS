import '../../../core/storage/record_dates.dart';
import '../../../shared/models/life_area.dart';
import '../domain/task.dart';

Map<String, Object?> taskToRecord(Task task) => {
  'title': task.title,
  'area': task.area?.name,
  'goalId': task.goalId,
  'milestoneId': task.milestoneId,
  'effortId': task.effortId,
  'day': ifPresent(task.day, dayToRecord),
  'minutes': task.minutes,
  'isPriority': task.isPriority,
  'createdAt': momentToRecord(task.createdAt),
  'completedAt': ifPresent(task.completedAt, momentToRecord),
};

Task taskFromRecord(String id, Map<String, Object?> record) => Task(
  id: id,
  title: record['title']! as String,
  area: ifPresent(record['area'] as String?, LifeArea.values.byName),
  goalId: record['goalId'] as String?,
  milestoneId: record['milestoneId'] as String?,
  // Tasks saved before projects and systems existed do not have this.
  effortId: record['effortId'] as String?,
  day: ifPresent(record['day'], dayFromRecord),
  minutes: record['minutes'] as int?,
  isPriority: record['isPriority']! as bool,
  createdAt: momentFromRecord(record['createdAt']),
  completedAt: ifPresent(record['completedAt'], momentFromRecord),
);
