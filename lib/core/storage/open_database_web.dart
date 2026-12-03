import 'package:sembast_web/sembast_web.dart';

import 'app_database.dart';

/// Opens the database in the browser's own storage (IndexedDB).
Future<Database> openAppDatabase() => databaseFactoryWeb.openDatabase(
  'ashuos',
  version: databaseVersion,
  mode: openMode,
);
