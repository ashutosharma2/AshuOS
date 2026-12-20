import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../domain/vision_item.dart';

/// Opens the folder for photos inside the app's own private folder.
Future<PhotoStore> openPhotoStore() async {
  final folder = await getApplicationSupportDirectory();
  return FilePhotoStore(Directory('${folder.path}/vision'));
}

/// Keeps each photo in a file of its own, so the records stay small and open
/// quickly.
class FilePhotoStore implements PhotoStore {
  const FilePhotoStore(this._folder);

  final Directory _folder;

  File _file(String id) => File('${_folder.path}/$id');

  @override
  Future<void> save(String id, Uint8List bytes) async {
    await _folder.create(recursive: true);
    // Written under another name first, so a photo is there whole or not at
    // all.
    final unfinished = File('${_folder.path}/$id.part');
    await unfinished.writeAsBytes(bytes, flush: true);
    await unfinished.rename(_file(id).path);
  }

  @override
  Future<Uint8List?> read(String id) async {
    final file = _file(id);
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> delete(String id) async {
    final file = _file(id);
    if (await file.exists()) await file.delete();
  }
}
