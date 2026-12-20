import 'package:sembast/sembast.dart';

import '../../../core/storage/app_database.dart';
import '../domain/month_view.dart';

/// The themes of the months, saved on this device: one record for a month.
class LocalThemeRepository implements ThemeRepository {
  const LocalThemeRepository(this._database);

  final Database _database;

  @override
  Future<Map<String, String>> all() async => {
    for (final record in await Stores.months.find(_database))
      record.key: record.value['theme']! as String,
  };

  @override
  Future<void> save(DateTime month, String theme) async {
    final record = Stores.months.record(monthKey(month));
    if (theme.isEmpty) {
      await record.delete(_database);
    } else {
      await record.put(_database, {'theme': theme});
    }
  }
}
