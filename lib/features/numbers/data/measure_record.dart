import '../../../core/storage/record_dates.dart';
import '../domain/measure.dart';

Map<String, Object?> measureToRecord(Measure measure) => {
  'title': measure.title,
  'unit': measure.unit,
  'goalId': measure.goalId,
  'target': measure.target,
  'createdAt': momentToRecord(measure.createdAt),
  'values': {
    for (final (:day, :value) in measure.entries) dayToRecord(day): value,
  },
};

Measure measureFromRecord(String id, Map<String, Object?> record) => Measure(
  id: id,
  title: record['title']! as String,
  unit: record['unit']! as String,
  goalId: record['goalId'] as String?,
  // A whole number comes back as an int.
  target: (record['target'] as num?)?.toDouble(),
  createdAt: momentFromRecord(record['createdAt']),
  values: {
    for (final MapEntry(:key, :value) in (record['values']! as Map).entries)
      dayFromRecord(key): (value as num).toDouble(),
  },
);
