import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';

import '../domain/vision_item.dart';
import 'photo_details.dart';

/// The longest side a photo is kept at. Enough for a full screen.
const _longestSide = 1600;

/// Phones and browsers make the photo smaller first. Computers hand over the
/// file as it is, so it needs a limit.
const _largestFile = 20 * 1024 * 1024;

/// Opens the device's photo library. The app only receives the photo that was
/// chosen, and never asks to see the others.
class LibraryPhotoPicker implements PhotoPicker {
  @override
  Future<PickedPhoto?> pick() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: _longestSide.toDouble(),
      maxHeight: _longestSide.toDouble(),
      imageQuality: 85,
      // Asking for more would need permission to see the whole library.
      requestFullMetadata: false,
    );
    if (file == null) return null;
    if (await file.length() > _largestFile) {
      throw const PhotoProblem(
        'That photo is larger than 20 MB. Choose a smaller one.',
      );
    }
    return cleanPhoto(await file.readAsBytes());
  }
}

/// A photo as it is kept: without the place and the time it was taken.
Future<PickedPhoto> cleanPhoto(Uint8List original) async {
  try {
    final bytes = await withoutDetails(original, longestSide: _longestSide);
    return (bytes: bytes, ratio: await _ratioOf(bytes));
  } on Object {
    throw const PhotoProblem(
      'AshuOS cannot open that file. Choose a JPEG or PNG photo.',
    );
  }
}

/// Height for a width of 1. Opening it also proves that it is a picture.
Future<double> _ratioOf(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: 200);
  final image = (await codec.getNextFrame()).image;
  final ratio = image.height / image.width;
  image.dispose();
  codec.dispose();
  return ratio;
}
