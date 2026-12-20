import 'dart:math';
import 'dart:typed_data';

import '../../../shared/utils/dates.dart';

/// The smallest and largest an item can be, as a share of the board's width.
const minVisionSize = 0.15;
const maxVisionSize = 1.0;

/// The furthest an item can be tilted, in degrees, either way.
const maxVisionAngle = 45.0;

/// How many characters fit on a note that is read from a distance.
const maxVisionWords = 160;

/// A photo or a note on the vision board (ADR-012). It is inspiration, so it
/// never enters the history and never moves a goal's progress.
///
/// Every place and size is a share of the board's width, so the board looks
/// the same on a phone and on a computer.
class VisionItem {
  const VisionItem({
    required this.id,
    required this.createdAt,
    required this.x,
    required this.y,
    required this.size,
    this.photoRatio,
    this.words = '',
    this.source = '',
    this.goalId,
    this.angle = 0,
    this.layer = 0,
  });

  final String id;
  final DateTime createdAt;

  /// The height of the photo for a width of 1. A note has none.
  final double? photoRatio;

  /// What a note says, or why a photo is here. Can be empty for a photo.
  final String words;

  /// Where a photo comes from. Can be empty.
  final String source;

  /// The goal it belongs to, if any.
  final String? goalId;

  /// The middle of the item.
  final double x;
  final double y;

  /// How wide it is.
  final double size;

  /// Tilted to the right, in degrees.
  final double angle;

  /// Items with a higher layer lie on top.
  final int layer;

  bool get isPhoto => photoRatio != null;

  double get height => size * (photoRatio ?? _noteRatio);
  double get bottom => y + height / 2;

  /// What to call it: its words, or what it is.
  String get name => words.isNotEmpty ? words : 'Photo without words';

  /// Moved, resized, tilted or lifted, and kept within reach.
  VisionItem placed({
    double? x,
    double? y,
    double? size,
    double? angle,
    int? layer,
  }) => VisionItem(
    id: id,
    createdAt: createdAt,
    photoRatio: photoRatio,
    words: words,
    source: source,
    goalId: goalId,
    x: (x ?? this.x).clamp(0, 1),
    y: max(0, y ?? this.y),
    size: (size ?? this.size).clamp(minVisionSize, maxVisionSize),
    angle: (angle ?? this.angle).clamp(-maxVisionAngle, maxVisionAngle),
    layer: layer ?? this.layer,
  );

  VisionItem described({
    required String words,
    required String source,
    required String? goalId,
  }) => VisionItem(
    id: id,
    createdAt: createdAt,
    photoRatio: photoRatio,
    words: words,
    source: source,
    goalId: goalId,
    x: x,
    y: y,
    size: size,
    angle: angle,
    layer: layer,
  );
}

const _noteRatio = 0.75;
const _edge = 0.02;
const _columnWidth = (1 - _edge * 3) / 2;

/// How tall the board is for a width of 1. It grows as things are added.
double boardHeight(List<VisionItem> items) =>
    items.fold(1.25, (height, item) => max(height, item.bottom + _edge));

/// The items in the order they are drawn, the top one last.
List<VisionItem> byLayer(List<VisionItem> items) => [...items]
  ..sort((a, b) {
    final byLayer = a.layer.compareTo(b.layer);
    return byLayer != 0 ? byLayer : a.createdAt.compareTo(b.createdAt);
  });

/// The layer above everything else.
int topLayer(List<VisionItem> items) =>
    items.fold(-1, (top, item) => max(top, item.layer)) + 1;

/// Puts a new item where the board has the most room, slightly tilted, on top
/// of the others.
VisionItem withPlace(VisionItem item, List<VisionItem> others) {
  final bottoms = [
    for (final column in [0, 1])
      others
          .where((other) => _touches(other, column))
          .fold(0.0, (bottom, other) => max(bottom, other.bottom)),
  ];
  final column = bottoms[0] <= bottoms[1] ? 0 : 1;
  final sized = item.placed(size: _columnWidth);
  return sized.placed(
    x: _columnMiddle(column),
    y: bottoms[column] + _edge + sized.height / 2,
    angle: const [-2.0, 2.0, 1.0, -1.0][others.length % 4],
    layer: topLayer(others),
  );
}

/// Straightens everything into two even columns, the oldest first.
List<VisionItem> tidied(List<VisionItem> items) {
  final bottoms = [0.0, 0.0];
  final result = <VisionItem>[];
  final inOrder = [...items]
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  for (final (i, item) in inOrder.indexed) {
    final column = bottoms[0] <= bottoms[1] ? 0 : 1;
    final sized = item.placed(size: _columnWidth, angle: 0, layer: i);
    result.add(
      sized.placed(
        x: _columnMiddle(column),
        y: bottoms[column] + _edge + sized.height / 2,
      ),
    );
    bottoms[column] += _edge + sized.height;
  }
  return result;
}

double _columnMiddle(int column) =>
    _edge + _columnWidth / 2 + column * (_columnWidth + _edge);

bool _touches(VisionItem item, int column) {
  final middle = _columnMiddle(column);
  return item.x - item.size / 2 < middle + _columnWidth / 2 &&
      item.x + item.size / 2 > middle - _columnWidth / 2;
}

/// One item for each day, in turn, so each of them comes back.
VisionItem? itemOfTheDay(List<VisionItem> items, DateTime now) {
  if (items.isEmpty) return null;
  final inOrder = [...items]
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  return inOrder[daysBetween(DateTime(2026), now) % items.length];
}

/// What is wrong with the words, or null when they are fine. Only a note
/// needs them.
String? wordsProblem(String value, {required bool isPhoto}) {
  final text = value.trim();
  if (text.isEmpty) return isPhoto ? null : 'Write something first.';
  return text.length > maxVisionWords
      ? 'That is ${text.length} characters. Shorten it to $maxVisionWords.'
      : null;
}

abstract interface class VisionRepository {
  /// Everything on the board, the oldest first.
  Future<List<VisionItem>> all();

  /// Adds these, or replaces the ones with the same ids, all together.
  Future<void> save(List<VisionItem> items);

  Future<void> delete(String id);
}

/// Where the photos themselves are kept, each under the id of its item.
abstract interface class PhotoStore {
  Future<void> save(String id, Uint8List bytes);

  /// The photo, or null when it is not there.
  Future<Uint8List?> read(String id);

  Future<void> delete(String id);
}

/// A photo the person has just chosen.
typedef PickedPhoto = ({Uint8List bytes, double ratio});

/// Why a chosen photo could not be used, in words for the person.
class PhotoProblem implements Exception {
  const PhotoProblem(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class PhotoPicker {
  /// Opens the photo library. Returns null when nothing was chosen.
  Future<PickedPhoto?> pick();
}
