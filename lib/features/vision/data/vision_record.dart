import '../../../core/storage/record_dates.dart';
import '../domain/vision_item.dart';

Map<String, Object?> visionToRecord(VisionItem item) => {
  'photoRatio': item.photoRatio,
  'words': item.words,
  'source': item.source,
  'goalId': item.goalId,
  'x': item.x,
  'y': item.y,
  'size': item.size,
  'angle': item.angle,
  'layer': item.layer,
  'createdAt': momentToRecord(item.createdAt),
};

VisionItem visionFromRecord(String id, Map<String, Object?> record) {
  // A whole number comes back as an int.
  double number(String name) => (record[name]! as num).toDouble();
  return VisionItem(
    id: id,
    photoRatio: (record['photoRatio'] as num?)?.toDouble(),
    words: record['words']! as String,
    source: record['source']! as String,
    goalId: record['goalId'] as String?,
    x: number('x'),
    y: number('y'),
    size: number('size'),
    angle: number('angle'),
    layer: record['layer']! as int,
    createdAt: momentFromRecord(record['createdAt']),
  );
}
