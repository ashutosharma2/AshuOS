import 'package:sembast/sembast.dart';

import '../../../core/storage/app_database.dart';
import '../domain/vision_item.dart';
import 'vision_record.dart';

/// The vision board saved on this device. The photos are kept beside it, in a
/// [PhotoStore].
class LocalVisionRepository implements VisionRepository {
  const LocalVisionRepository(this._database);

  final Database _database;

  @override
  Future<List<VisionItem>> all() async {
    final found = await Stores.vision.find(_database);
    return [
      for (final record in found) visionFromRecord(record.key, record.value),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<void> save(List<VisionItem> items) =>
      _database.transaction((transaction) async {
        for (final item in items) {
          await Stores.vision
              .record(item.id)
              .put(transaction, visionToRecord(item));
        }
      });

  @override
  Future<void> delete(String id) async {
    await Stores.vision.record(id).delete(_database);
  }
}
