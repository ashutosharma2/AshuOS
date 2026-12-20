import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_database.dart';
import '../data/library_photo_picker.dart';
import '../data/local_vision_repository.dart';
import '../data/photo_store_web.dart'
    if (dart.library.io) '../data/photo_store_io.dart';
import '../domain/vision_item.dart';

final visionRepositoryProvider = FutureProvider<VisionRepository>(
  (ref) async =>
      LocalVisionRepository(await ref.watch(databaseProvider.future)),
);

final photoStoreProvider = FutureProvider<PhotoStore>((_) => openPhotoStore());

final photoPickerProvider = Provider<PhotoPicker>((_) => LibraryPhotoPicker());

/// One photo. It leaves the memory when no screen shows it.
final photoProvider = FutureProvider.autoDispose.family<Uint8List?, String>(
  (ref, id) async => (await ref.watch(photoStoreProvider.future)).read(id),
);

final visionProvider = AsyncNotifierProvider<VisionNotifier, List<VisionItem>>(
  VisionNotifier.new,
);

/// Everything on the vision board. The list changes only after a change has
/// been saved, so the screen never shows something that would be gone after a
/// restart.
class VisionNotifier extends AsyncNotifier<List<VisionItem>> {
  @override
  Future<List<VisionItem>> build() async =>
      (await ref.watch(visionRepositoryProvider.future)).all();

  /// Adds a note, or a photo together with its [photo] bytes.
  Future<void> add(VisionItem item, {Uint8List? photo}) =>
      _change((repository, items) async {
        final placed = withPlace(item, items);
        if (photo != null) {
          // The photo first: an item without its photo would be a hole.
          final photos = await ref.read(photoStoreProvider.future);
          await photos.save(item.id, photo);
        }
        await repository.save([placed]);
        return [...items, placed];
      });

  /// Changes the item as it is now. Does nothing if it has been removed.
  Future<void> edit(String id, VisionItem Function(VisionItem item) edit) =>
      _change((repository, items) async {
        final result = [
          for (final item in items) item.id == id ? edit(item) : item,
        ];
        await repository.save([
          for (final item in result)
            if (item.id == id) item,
        ]);
        return result;
      });

  Future<void> bringToFront(String id) => _change((repository, items) async {
    final layer = topLayer(items);
    final result = [
      for (final item in items)
        item.id == id ? item.placed(layer: layer) : item,
    ];
    await repository.save(result);
    return result;
  });

  Future<void> tidyUp() => _change((repository, items) async {
    final result = tidied(items);
    await repository.save(result);
    return result;
  });

  /// Puts everything that is still here back where [before] had it.
  Future<void> putBack(List<VisionItem> before) =>
      _change((repository, items) async {
        final places = {for (final item in before) item.id: item};
        final result = [
          for (final item in items)
            switch (places[item.id]) {
              null => item,
              final old => item.placed(
                x: old.x,
                y: old.y,
                size: old.size,
                angle: old.angle,
                layer: old.layer,
              ),
            },
        ];
        await repository.save(result);
        return result;
      });

  Future<void> remove(String id) => _change((repository, items) async {
    await repository.delete(id);
    await (await ref.read(photoStoreProvider.future)).delete(id);
    return [
      for (final item in items)
        if (item.id != id) item,
    ];
  });

  Future<void> _change(
    Future<List<VisionItem>> Function(
      VisionRepository repository,
      List<VisionItem> items,
    )
    change,
  ) => ref.read(changeQueueProvider).run(() async {
    final repository = await ref.read(visionRepositoryProvider.future);
    state = AsyncData(await change(repository, await future));
  });
}
