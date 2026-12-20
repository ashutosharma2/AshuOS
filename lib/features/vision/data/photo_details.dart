import 'dart:typed_data';
import 'dart:ui' as ui;

/// The photo without what the camera wrote into the file, such as the place
/// and the time it was taken. Phones pass that on with a chosen photo.
///
/// A JPEG keeps its picture as it is. Anything else is drawn again, at most
/// [longestSide] wide or high.
Future<Uint8List> withoutDetails(
  Uint8List bytes, {
  required int longestSide,
}) async => _plainJpeg(bytes) ?? await _redrawn(bytes, longestSide);

Future<Uint8List> _redrawn(Uint8List bytes, int longestSide) async {
  final codec = await ui.instantiateImageCodecWithSize(
    await ui.ImmutableBuffer.fromUint8List(bytes),
    getTargetSize: (width, height) {
      if (width <= longestSide && height <= longestSide) {
        return const ui.TargetImageSize();
      }
      return width > height
          ? ui.TargetImageSize(width: longestSide)
          : ui.TargetImageSize(height: longestSide);
    },
  );
  final image = (await codec.getNextFrame()).image;
  final drawn = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  codec.dispose();
  return drawn!.buffer.asUint8List();
}

/// Copies only the parts of a JPEG that are needed to draw it. Null when it is
/// not a JPEG, or not a complete one.
///
/// A JPEG is a list of parts. Each starts with 0xFF and its kind, and most
/// then give their length.
Uint8List? _plainJpeg(Uint8List bytes) {
  if (bytes.length < 4 || bytes[0] != 0xFF || bytes[1] != 0xD8) return null;
  final data = ByteData.sublistView(bytes);
  final result = BytesBuilder()..add([0xFF, 0xD8]);
  var at = 2;
  while (at + 4 <= bytes.length) {
    if (bytes[at] != 0xFF) return null;
    final kind = bytes[at + 1];
    if (kind == 0xFF) {
      at++; // Padding between two parts.
      continue;
    }
    final end = at + 2 + data.getUint16(at + 2);
    if (end > bytes.length) return null;
    final part = Uint8List.sublistView(bytes, at, end);
    if (kind == 0xE1) {
      if (_turn(part) case final turn?) result.add(_onlyTurn(turn));
    } else if (_isNeeded(kind, part)) {
      result.add(part);
    }
    at = end;
    if (kind != 0xDA) continue;

    // The picture itself follows, up to the next part.
    while (at + 1 < bytes.length &&
        (bytes[at] != 0xFF ||
            bytes[at + 1] == 0x00 ||
            (bytes[at + 1] >= 0xD0 && bytes[at + 1] <= 0xD7))) {
      at++;
    }
    result.add(Uint8List.sublistView(bytes, end, at));
    if (at + 1 < bytes.length && bytes[at + 1] == 0xD9) {
      // Whatever comes after the end, such as a second picture, is left out.
      result.add([0xFF, 0xD9]);
      return result.takeBytes();
    }
  }
  return null;
}

/// Comments and the parts that apps and cameras add are not needed, apart from
/// three: the basic header, the colours, and how the colours are stored.
bool _isNeeded(int kind, Uint8List part) => switch (kind) {
  0xFE => false,
  0xE0 || 0xEE => true,
  0xE2 => _startsWith(part, 'ICC_PROFILE'),
  >= 0xE1 && <= 0xEF => false,
  _ => true,
};

bool _startsWith(Uint8List part, String name) =>
    part.length >= 4 + name.length &&
    String.fromCharCodes(part, 4, 4 + name.length) == name;

/// Which way up the photo is, from 1 to 8, or null when it does not say.
int? _turn(Uint8List part) {
  const start = 10; // After the kind, the length and the word Exif.
  if (!_startsWith(part, 'Exif') || part.length < start + 8) return null;
  final data = ByteData.sublistView(part, start);
  final order = data.getUint8(0) == 0x49 ? Endian.little : Endian.big;
  final list = data.getUint32(4, order);
  if (list + 2 > data.lengthInBytes) return null;
  final count = data.getUint16(list, order);
  for (var i = 0; i < count; i++) {
    final entry = list + 2 + i * 12;
    if (entry + 12 > data.lengthInBytes) return null;
    if (data.getUint16(entry, order) == 0x0112) {
      final turn = data.getUint16(entry + 8, order);
      return turn >= 1 && turn <= 8 ? turn : null;
    }
  }
  return null;
}

/// The part that says which way up a photo is, and nothing more.
List<int> _onlyTurn(int turn) => [
  ...[0xFF, 0xE1, 0, 34],
  ...'Exif'.codeUnits, 0, 0, //
  ...'MM'.codeUnits, 0, 42, 0, 0, 0, 8, //
  ...[0, 1, 0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, turn, 0, 0],
  ...[0, 0, 0, 0],
];
