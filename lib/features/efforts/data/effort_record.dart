import '../../../core/storage/record_dates.dart';
import '../../../shared/models/life_area.dart';
import '../domain/effort.dart';

Map<String, Object?> effortToRecord(Effort effort) => {
  'kind': effort.kind.name,
  'title': effort.title,
  'note': effort.note,
  'area': effort.area.name,
  'goalId': effort.goalId,
  'createdAt': momentToRecord(effort.createdAt),
  'targetDate': ifPresent(effort.targetDate, dayToRecord),
  'endedAt': ifPresent(effort.endedAt, momentToRecord),
};

Effort effortFromRecord(String id, Map<String, Object?> record) => Effort(
  id: id,
  kind: EffortKind.values.byName(record['kind']! as String),
  title: record['title']! as String,
  note: record['note']! as String,
  area: LifeArea.values.byName(record['area']! as String),
  goalId: record['goalId'] as String?,
  createdAt: momentFromRecord(record['createdAt']),
  targetDate: ifPresent(record['targetDate'], dayFromRecord),
  endedAt: ifPresent(record['endedAt'], momentFromRecord),
);
