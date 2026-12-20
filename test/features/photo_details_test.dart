import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:ashuos/features/vision/data/library_photo_picker.dart';
import 'package:ashuos/features/vision/data/photo_details.dart';
import 'package:ashuos/features/vision/domain/vision_item.dart';
import 'package:flutter_test/flutter_test.dart';

/// An invented picture, 16 wide and 8 high: red on the left, blue on the right.
final _plain = base64Decode(
  '/9j/4AAQSkZJRgABAQAASABIAAD/wAARCAAIABADASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAA'
  'AAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJx'
  'FDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWm'
  'NkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXG'
  'x8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAA'
  'ECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKR'
  'obHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2'
  'hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK'
  '0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9sAQwACAgICAgIEAgIEBgQEBAYIBgYGBggKCA'
  'gICAgKDAoKCgoKCgwMDAwMDAwMDg4ODg4OEBAQEBASEhISEhISEhIS/9sAQwEDAwMFBAUIBAQI'
  'Ew0LDRMTExMTExMTExMTExMTExMTExMTExMTExMTExMTExMTExMTExMTExMTExMTExMTExMT/9'
  '0ABAAB/9oADAMBAAIRAxEAPwD4/rk66yuTr7jwL/5j/wDuH/7kP0j6QH/Mu/7i/wDuM//Z',
);

const _place = 'INVENTED PLACE 12.34 N';

List<int> _part(int kind, List<int> body) => [
  0xFF,
  kind,
  (body.length + 2) >> 8,
  (body.length + 2) & 0xFF,
  ...body,
];

/// What a camera adds: the way up, and where the photo was taken.
List<int> _camera({required int turn, bool little = false}) {
  final number = ByteData(26);
  final order = little ? Endian.little : Endian.big;
  number
    ..setUint16(0, little ? 0x4949 : 0x4D4D)
    ..setUint16(2, 42, order)
    ..setUint32(4, 8, order)
    ..setUint16(8, 1, order)
    ..setUint16(10, 0x0112, order)
    ..setUint16(12, 3, order)
    ..setUint32(14, 1, order)
    ..setUint16(18, turn, order);
  return _part(0xE1, [
    ...'Exif'.codeUnits,
    0,
    0,
    ...number.buffer.asUint8List(),
    ..._place.codeUnits,
  ]);
}

/// The picture with these parts after its start, and [after] its end.
Uint8List _photo(List<int> parts, {List<int> after = const []}) =>
    Uint8List.fromList([
      ..._plain.take(2),
      ...parts,
      ..._plain.skip(2),
      ...after,
    ]);

/// Its width, its height, and every pixel in words, so two can be compared.
Future<(int, int, String)> _seen(Uint8List bytes) async {
  final image = (await (await ui.instantiateImageCodec(
    bytes,
  )).getNextFrame()).image;
  final pixels = await image.toByteData();
  return (image.width, image.height, pixels!.buffer.asUint8List().join(' '));
}

bool _tells(Uint8List bytes) => latin1.decode(bytes).contains(_place);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Uint8List> clean(Uint8List bytes) =>
      withoutDetails(bytes, longestSide: 1600);

  test('a photo loses its place, and looks the same', () async {
    final photo = _photo([
      ..._camera(turn: 1),
      ..._part(0xE1, 'http://ns.adobe.com/xap/1.0/ $_place'.codeUnits),
      ..._part(0xED, 'Photoshop 3.0 $_place'.codeUnits),
      ..._part(0xE2, 'MPF $_place'.codeUnits),
      ..._part(0xFE, _place.codeUnits),
    ], after: _photo(_camera(turn: 1)));
    expect(_tells(photo), isTrue);
    final result = await clean(photo);
    expect(_tells(result), isFalse);
    expect(await _seen(result), await _seen(_plain));
    expect(result.length, lessThan(_plain.length + 40));
  });

  for (final little in [false, true]) {
    test('a turned photo stays the right way up (little: $little)', () async {
      for (final turn in [3, 6, 8]) {
        final photo = _photo(_camera(turn: turn, little: little));
        final result = await clean(photo);
        expect(_tells(result), isFalse);
        final (width, height, pixels) = await _seen(result);
        expect((width, height), turn == 3 ? (16, 8) : (8, 16));
        expect((width, height, pixels), await _seen(photo));
      }
    });
  }

  test('the colours it was saved with are kept', () async {
    final colours = _part(0xE2, 'ICC_PROFILE'.codeUnits + [0, 1, 1, 7, 7]);
    final result = await clean(_photo(colours));
    expect(latin1.decode(result), contains('ICC_PROFILE'));
  });

  test(
    'anything else is drawn again, and made smaller if it is large',
    () async {
      final image = (await (await ui.instantiateImageCodec(
        _plain,
      )).getNextFrame()).image;
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      final result = await withoutDetails(png, longestSide: 8);
      final (width, height, _) = await _seen(result);
      expect((width, height), (8, 4));
      final (same, _, _) = await _seen(await clean(png));
      expect(same, 16);
    },
  );

  test('the photo that is kept is the clean one', () async {
    final kept = await cleanPhoto(_photo(_camera(turn: 6)));
    expect(_tells(kept.bytes), isFalse);
    expect(kept.ratio, closeTo(2, 0.02));
  });

  test('a file that is cut short or no picture is refused', () async {
    for (final broken in [
      Uint8List(0),
      Uint8List.fromList('not a picture'.codeUnits),
      Uint8List.sublistView(_photo(_camera(turn: 6)), 0, 30),
    ]) {
      await expectLater(cleanPhoto(broken), throwsA(isA<PhotoProblem>()));
    }
  });
}
