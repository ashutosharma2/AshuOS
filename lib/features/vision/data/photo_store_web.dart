import 'dart:typed_data';

import 'package:sembast/blob.dart';
import 'package:sembast_web/sembast_web.dart';

import '../domain/vision_item.dart';

/// Opens a separate store in the browser, so photos never slow down the
/// records.
Future<PhotoStore> openPhotoStore() async =>
    _BrowserPhotoStore(await databaseFactoryWeb.openDatabase('ashuos-photos'));

class _BrowserPhotoStore implements PhotoStore {
  const _BrowserPhotoStore(this._database);

  static final _photos = StoreRef<String, Blob>('photos');

  final Database _database;

  @override
  Future<void> save(String id, Uint8List bytes) async {
    await _photos.record(id).put(_database, Blob(bytes));
  }

  @override
  Future<Uint8List?> read(String id) async =>
      (await _photos.record(id).get(_database))?.bytes;

  @override
  Future<void> delete(String id) async {
    await _photos.record(id).delete(_database);
  }
}
