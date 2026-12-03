import '../../../core/storage/record_dates.dart';
import '../../../shared/models/life_area.dart';
import '../domain/goal.dart';

Map<String, Object?> goalToRecord(Goal goal) => {
  'title': goal.title,
  'why': goal.why,
  'area': goal.area.name,
  'createdAt': momentToRecord(goal.createdAt),
  'targetDate': ifPresent(goal.targetDate, dayToRecord),
  'completedAt': ifPresent(goal.completedAt, momentToRecord),
  'milestones': [
    for (final milestone in goal.milestones)
      {
        'id': milestone.id,
        'title': milestone.title,
        'doneWhen': milestone.doneWhen,
        'completedAt': ifPresent(milestone.completedAt, momentToRecord),
      },
  ],
};

Goal goalFromRecord(String id, Map<String, Object?> record) => Goal(
  id: id,
  title: record['title']! as String,
  why: record['why']! as String,
  area: LifeArea.values.byName(record['area']! as String),
  createdAt: momentFromRecord(record['createdAt']),
  targetDate: ifPresent(record['targetDate'], dayFromRecord),
  completedAt: ifPresent(record['completedAt'], momentFromRecord),
  milestones: [
    for (final milestone in (record['milestones']! as List).cast<Map>())
      Milestone(
        id: milestone['id'] as String,
        title: milestone['title'] as String,
        doneWhen: milestone['doneWhen'] as String,
        completedAt: ifPresent(milestone['completedAt'], momentFromRecord),
      ),
  ],
);
