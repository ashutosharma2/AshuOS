import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

import 'app_database.dart';

/// Opens the database in the app's own private folder.
Future<Database> openAppDatabase() async {
  final folder = await getApplicationSupportDirectory();
  return openDatabaseFile(File('${folder.path}/ashuos.db'));
}

Future<Database> openDatabaseFile(File file) async {
  await repairUnfinishedWrite(file);
  return databaseFactoryIo.openDatabase(
    file.path,
    version: databaseVersion,
    mode: openMode,
  );
}

/// If the app stopped in the middle of a save, the file ends in half a line.
/// That half was never a finished save, so it is cut off, after a copy is
/// kept. Any other damage is left alone, and opening the file reports it.
Future<void> repairUnfinishedWrite(File file) async {
  const newline = 0x0A;
  if (!await file.exists()) return;
  final bytes = await file.readAsBytes();
  if (bytes.isEmpty || bytes.last == newline) return;

  final keep = bytes.lastIndexOf(newline) + 1;
  if (_isWholeRecord(bytes.sublist(keep))) {
    await file.writeAsBytes(
      const [newline],
      mode: FileMode.append,
      flush: true,
    );
    return;
  }
  await file.copy('${file.path}.damaged');
  final open = await file.open(mode: FileMode.append);
  try {
    await open.truncate(keep);
    await open.flush();
  } finally {
    await open.close();
  }
}

bool _isWholeRecord(List<int> line) {
  try {
    return jsonDecode(utf8.decode(line)) is Map;
  } on FormatException {
    return false;
  }
}
