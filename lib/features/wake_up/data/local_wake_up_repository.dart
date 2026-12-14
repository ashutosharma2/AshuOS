import 'package:sembast/sembast.dart';

import '../../../core/storage/app_database.dart';
import '../domain/wake_up.dart';

/// The morning notification's settings, saved on this device.
class LocalWakeUpRepository implements WakeUpRepository {
  const LocalWakeUpRepository(this._database);

  final Database _database;

  static final _record = Stores.settings.record('wakeUp');

  @override
  Future<WakeUpSettings> settings() async {
    final saved = await _record.get(_database);
    if (saved == null) return const WakeUpSettings();
    return WakeUpSettings(
      isOn: saved['isOn']! as bool,
      hour: saved['hour']! as int,
      minute: saved['minute']! as int,
      showDetails: saved['showDetails']! as bool,
      // Only a choice is ever saved.
      isDecided: true,
    );
  }

  @override
  Future<void> save(WakeUpSettings settings) async {
    await _record.put(_database, {
      'isOn': settings.isOn,
      'hour': settings.hour,
      'minute': settings.minute,
      'showDetails': settings.showDetails,
    });
  }
}
