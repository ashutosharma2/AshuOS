import 'package:sembast/sembast.dart';

import '../../../core/storage/app_database.dart';
import '../domain/measure.dart';
import 'measure_record.dart';

/// Numbers saved on this device.
class LocalMeasureRepository implements MeasureRepository {
  const LocalMeasureRepository(this._database);

  final Database _database;

  @override
  Future<List<Measure>> all() async {
    final found = await Stores.numbers.find(_database);
    return [
      for (final record in found) measureFromRecord(record.key, record.value),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<void> save(Measure measure) async {
    await Stores.numbers
        .record(measure.id)
        .put(_database, measureToRecord(measure));
  }

  @override
  Future<void> delete(String id) async {
    await Stores.numbers.record(id).delete(_database);
  }
}
