import 'dart:io';

import 'package:ashuos/core/router/app_router.dart';
import 'package:ashuos/core/storage/app_database.dart';
import 'package:ashuos/features/vision/data/photo_store_io.dart';
import 'package:ashuos/features/vision/data/vision_record.dart';
import 'package:ashuos/features/vision/domain/vision_item.dart';
import 'package:ashuos/features/vision/presentation/vision_board.dart';
import 'package:ashuos/features/vision/presentation/vision_picture.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast.dart' hide Finder;

import '../fixtures.dart';
import '../helpers.dart';

Finder onBoard(String id) => find.byKey(ValueKey(id));

Future<VisionItem> saved(Database database, String id) async =>
    visionFromRecord(id, (await Stores.vision.record(id).get(database))!);

void main() {
  group('a place on the board', () {
    test('is kept within reach', () {
      final item = testNote('a');
      final far = item.placed(x: 3, y: -2, size: 9, angle: 200);
      expect((far.x, far.y, far.size, far.angle), (1, 0, 1, 45));
      final near = item.placed(x: -3, size: 0, angle: -200);
      expect((near.x, near.size, near.angle), (0, minVisionSize, -45));
    });

    test('moving an item changes its place and nothing else', () {
      final item = testPhoto('a', words: 'The sea', goalId: 'swim');
      final moved = item.placed(x: 0.1, y: 0.9);
      expect((moved.x, moved.y), (0.1, 0.9));
      expect(visionToRecord(moved), {
        ...visionToRecord(item),
        'x': 0.1,
        'y': 0.9,
      });
    });

    test('the board grows with its lowest item, and is never too short', () {
      expect(boardHeight([]), 1.25);
      expect(boardHeight([testNote('a')]), 1.25);
      final low = testPhoto('b', y: 2); // 0.4 wide, so 0.6 high.
      expect(boardHeight([testNote('a'), low]), closeTo(2.32, 0.001));
    });

    test('a new item goes where there is room, on top, not over another', () {
      final items = <VisionItem>[];
      for (var i = 0; i < 6; i++) {
        items.add(
          withPlace(
            i.isEven
                ? testPhoto('$i', createdMinute: i)
                : testNote('$i', createdMinute: i),
            items,
          ),
        );
      }
      expect([for (final item in items) item.layer], [0, 1, 2, 3, 4, 5]);
      for (final a in items) {
        expect(a.x - a.size / 2, greaterThanOrEqualTo(0));
        expect(a.x + a.size / 2, lessThanOrEqualTo(1));
        for (final b in items) {
          if (a.id == b.id) continue;
          final apart =
              (a.x - b.x).abs() >= (a.size + b.size) / 2 ||
              (a.y - b.y).abs() >= (a.height + b.height) / 2;
          expect(apart, isTrue, reason: '${a.id} covers ${b.id}');
        }
      }
    });

    test('a new item stays clear of one that covers both columns', () {
      final wide = testNote('wide', y: 0.4, size: 0.9);
      final added = withPlace(testNote('new'), [wide]);
      expect(added.y - added.height / 2, greaterThan(wide.bottom));
    });

    test('tidying makes two straight columns and keeps the words', () {
      final messy = [
        testNote('b', x: 0.9, y: 3, angle: 30, layer: 9, createdMinute: 2),
        testPhoto('a', words: 'A view', x: 0.1, y: 2, createdMinute: 1),
      ];
      final tidy = tidied(messy);
      expect([for (final item in tidy) item.id], ['a', 'b']);
      expect([for (final item in tidy) item.angle], [0, 0]);
      expect(tidy.first.words, 'A view');
      expect(tidy.first.x, lessThan(0.5));
      expect(tidy.last.x, greaterThan(0.5));
      expect(boardHeight(tidy), 1.25);
    });

    test('the top layer is drawn last', () {
      final items = [
        testNote('top', layer: 5),
        testNote('late', createdMinute: 3),
        testNote('early'),
      ];
      expect(
        [for (final item in byLayer(items)) item.id],
        ['early', 'late', 'top'],
      );
      expect(topLayer(items), 6);
      expect(topLayer([]), 0);
    });
  });

  test('each day brings the next item, and then they come back', () {
    final items = [
      for (var i = 0; i < 3; i++) testNote('$i', createdMinute: i),
    ];
    final seen = [
      for (var day = 1; day <= 4; day++)
        itemOfTheDay(items, DateTime(2026, 12, day, 7))!.id,
    ];
    expect(seen.take(3).toSet(), {'0', '1', '2'});
    expect(seen.last, seen.first);
    expect(
      itemOfTheDay(items, DateTime(2026, 12, 1, 23))!.id,
      itemOfTheDay(items, DateTime(2026, 12))!.id,
    );
    expect(itemOfTheDay([], testNow), null);
  });

  test('a note needs words, a photo does not, and neither can be long', () {
    expect(wordsProblem('  ', isPhoto: false), isNotNull);
    expect(wordsProblem('  ', isPhoto: true), null);
    expect(wordsProblem('a' * maxVisionWords, isPhoto: false), null);
    expect(
      wordsProblem('a' * (maxVisionWords + 1), isPhoto: true),
      contains('161'),
    );
  });

  group('saving', () {
    test('a record keeps everything', () {
      for (final item in [
        testNote('a', goalId: 'read', angle: -3.5, layer: 2),
        testPhoto(
          'b',
          words: 'Why',
        ).described(words: 'Why', source: 'A magazine', goalId: null),
      ]) {
        final record = visionToRecord(item);
        expect(visionToRecord(visionFromRecord(item.id, record)), record);
      }
    });

    test('a photo file is kept, read back and removed', () async {
      final folder = await Directory.systemTemp.createTemp('ashuos-photos');
      addTearDown(() => folder.delete(recursive: true));
      final photos = FilePhotoStore(Directory('${folder.path}/vision'));
      expect(await photos.read('a'), null);
      await photos.delete('a');
      await photos.save('a', Uint8List.fromList([1, 2, 3]));
      expect(await photos.read('a'), [1, 2, 3]);
      expect(Directory('${folder.path}/vision').listSync(), hasLength(1));
      await photos.delete('a');
      expect(await photos.read('a'), null);
    });
  });

  group('on the screen', () {
    testWidgets('a note is added, kept, changed and deleted', (tester) async {
      final database = await pumpApp(tester, size: tall);
      await go(tester, '/goals');
      await tap(tester, find.text('Vision board'));
      expect(find.text('An empty board'), findsOneWidget);

      await tap(tester, find.text('Add note'));
      await tap(tester, find.text('Add note').last);
      expect(find.text('Write something first.'), findsOneWidget);
      await tester.enterText(field('Note'), '  Strong at sixty  ');
      await choose(tester, 'Goal', 'Swim 2 km without stopping');
      await tap(tester, find.text('Add note').last);
      expect(find.text('Strong at sixty'), findsOneWidget);

      await restart(tester, database);
      await go(tester, AppRoutes.vision);
      await tap(tester, find.text('Strong at sixty'));
      await tap(tester, find.byTooltip('Edit'));
      await tester.enterText(field('Note'), 'Strong at eighty');
      await tap(tester, find.text('Save'));
      expect(find.text('Strong at eighty'), findsWidgets);

      await tap(tester, find.byTooltip('Edit'));
      await tap(tester, find.text('Delete'));
      await tap(tester, find.text('Delete').last);
      expect(find.text('An empty board'), findsOneWidget);
      expect(await Stores.vision.count(database), 0);
    });

    testWidgets('a chosen photo is shown first, then kept', (tester) async {
      final photos = FakePhotos();
      final database = await pumpApp(
        tester,
        size: tall,
        photos: photos,
        picker: FakePhotoPicker(() async => (bytes: tinyPhoto, ratio: 0.75)),
      );
      await go(tester, AppRoutes.vision);
      await tap(tester, find.text('Add photo'));
      expect(find.text('New photo'), findsOneWidget);
      expect(photos.saved, isEmpty);

      await tester.enterText(field('Why it is here'), 'A quiet house');
      await tester.enterText(field('Where it comes from'), 'A magazine');
      await tap(tester, find.text('Add photo').last);
      final id = photos.saved.keys.single;
      final item = await saved(database, id);
      expect(item.photoRatio, 0.75);
      expect((item.words, item.source), ('A quiet house', 'A magazine'));
      expect(onBoard(id), findsOneWidget);

      await tap(tester, onBoard(id));
      await tap(tester, find.byTooltip('Edit'));
      await tap(tester, find.text('Delete'));
      await tap(tester, find.text('Delete').last);
      expect(photos.saved, isEmpty);
    });

    testWidgets('choosing nothing changes nothing', (tester) async {
      await pumpApp(tester, size: tall);
      await go(tester, AppRoutes.vision);
      await tap(tester, find.text('Add photo'));
      expect(find.text('New photo'), findsNothing);
      expect(find.text('An empty board'), findsOneWidget);
    });

    testWidgets('a file that is no photo is explained', (tester) async {
      await pumpApp(
        tester,
        size: tall,
        picker: FakePhotoPicker(
          () async => throw const PhotoProblem('Choose a JPEG.'),
        ),
      );
      await go(tester, AppRoutes.vision);
      await tap(tester, find.text('Add photo'));
      expect(find.text('Choose a JPEG.'), findsOneWidget);
      expect(find.text('New photo'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('only a selected item follows the finger', (tester) async {
      final database = await memoryDatabase(vision: [testNote('a')]);
      await pumpApp(tester, size: const Size(393, 700), database: database);
      await go(tester, AppRoutes.vision);
      final before = tester.getCenter(onBoard('a'));

      await tester.timedDrag(
        onBoard('a'),
        const Offset(60, 0),
        const Duration(milliseconds: 300),
      );
      await tester.pumpAndSettle();
      expect((await saved(database, 'a')).x, 0.5);

      await tap(tester, onBoard('a'));
      await tester.timedDrag(
        onBoard('a'),
        const Offset(60, 40),
        const Duration(milliseconds: 300),
      );
      await tester.pumpAndSettle();
      final after = tester.getCenter(onBoard('a'));
      expect(after.dx - before.dx, closeTo(60, 12));
      expect(after.dy - before.dy, closeTo(40, 12));
      final item = await saved(database, 'a');
      expect(item.x, greaterThan(0.6));
      expect(item.y, greaterThan(0.35));
    });

    testWidgets('two fingers make it larger and tilt it', (tester) async {
      final database = await memoryDatabase(vision: [testNote('a')]);
      await pumpApp(tester, size: tall, database: database);
      await go(tester, AppRoutes.vision);
      await tap(tester, onBoard('a'));
      final middle = tester.getCenter(onBoard('a'));
      final one = await tester.startGesture(middle - const Offset(20, 0));
      final two = await tester.startGesture(middle + const Offset(20, 0));
      for (var i = 0; i < 5; i++) {
        await one.moveBy(const Offset(-4, -1));
        await two.moveBy(const Offset(4, 1));
        await tester.pump();
      }
      await one.up();
      await two.up();
      await tester.pumpAndSettle();
      final item = await saved(database, 'a');
      expect(item.size, greaterThan(0.5));
      expect(item.angle, greaterThan(2));
    });

    testWidgets('the sliders, straighten and bring to front are kept', (
      tester,
    ) async {
      final database = await memoryDatabase(
        vision: [
          testNote('a', angle: 10, x: 0.3),
          testNote('b', layer: 4, x: 0.7, y: 0.9),
        ],
      );
      await pumpApp(tester, size: tall, database: database);
      await go(tester, AppRoutes.vision);
      await tap(tester, onBoard('a'));
      await tester.drag(find.byType(Slider).first, const Offset(80, 0));
      await tester.pumpAndSettle();
      expect((await saved(database, 'a')).size, greaterThan(0.5));
      await tester.drag(find.byType(Slider).last, const Offset(-80, 0));
      await tester.pumpAndSettle();
      expect((await saved(database, 'a')).angle, lessThan(0));
      await tap(tester, find.byTooltip('Straighten'));
      expect((await saved(database, 'a')).angle, 0);
      await tap(tester, find.byTooltip('Bring to front'));
      expect((await saved(database, 'a')).layer, 5);
      await tap(tester, find.byTooltip('Done'));
      expect(find.byType(Slider), findsNothing);
    });

    testWidgets('tidying up can be undone', (tester) async {
      final database = await memoryDatabase(
        vision: [testNote('a', x: 0.9, y: 2, angle: 12)],
      );
      await pumpApp(tester, size: tall, database: database);
      await go(tester, AppRoutes.vision);
      await tap(tester, find.text('Tidy up'));
      expect((await saved(database, 'a')).angle, 0);
      await tap(tester, find.text('Undo'));
      final item = await saved(database, 'a');
      expect((item.x, item.y, item.angle), (0.9, 2, 12));
    });

    testWidgets('the arrow keys move the selected item', (tester) async {
      final database = await memoryDatabase(vision: [testNote('a')]);
      await pumpApp(tester, size: const Size(1440, 1400), database: database);
      await go(tester, AppRoutes.vision);
      Focus.of(
        tester.element(
          find.descendant(
            of: onBoard('a'),
            matching: find.byType(VisionPicture),
          ),
        ),
      ).requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsNWidgets(2));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      final item = await saved(database, 'a');
      expect(item.x, closeTo(0.52, 0.001));
      expect(item.y, closeTo(0.28, 0.001));
    });

    testWidgets('full screen shows the board alone, and closes', (
      tester,
    ) async {
      await pumpApp(
        tester,
        size: const Size(393, 852),
        database: await memoryDatabase(vision: [testNote('a')]),
      );
      await go(tester, AppRoutes.vision);
      await tap(tester, find.text('Full screen'));
      expect(find.byType(VisionBoard), findsOneWidget);
      expect(find.text('Add note'), findsNothing);
      await tap(tester, find.byTooltip('Close'));
      expect(find.text('Add note'), findsOneWidget);
    });

    testWidgets('Home shows one item, and it opens its goal', (tester) async {
      await pumpApp(
        tester,
        size: const Size(393, 3000),
        database: await memoryDatabase(
          goals: testGoals,
          vision: [testNote('a', words: 'Strong at sixty', goalId: 'swim')],
        ),
      );
      expect(find.text('What it is for'), findsOneWidget);
      expect(find.text('For “Swim 2 km without stopping”'), findsOneWidget);
      await tap(tester, find.text('Strong at sixty'));
      expect(find.text('“Strong at sixty”'), findsOneWidget);
      await go(tester, AppRoutes.goal('read'));
      expect(find.text('What it is for'), findsNothing);
    });

    testWidgets('Home says nothing about an empty board', (tester) async {
      await pumpApp(tester, size: tall);
      expect(find.text('What it is for'), findsNothing);
    });

    testWidgets('it is never progress, and outlives its goal', (tester) async {
      final database = await memoryDatabase(
        goals: testGoals,
        vision: [
          testNote('a', goalId: 'trek'),
          testNote('b', goalId: 'swim', y: 0.9),
        ],
      );
      final history = await Stores.history.count(database);
      await pumpApp(tester, size: tall, database: database);
      await go(tester, AppRoutes.goal('trek'));
      expect(
        find.text('No milestones yet. They show you are getting closer.'),
        findsOneWidget,
      );
      await tap(tester, find.text('Edit goal'));
      await tap(tester, find.text('Delete goal'));
      await tap(tester, find.text('Delete'));
      expect((await saved(database, 'a')).goalId, null);
      expect((await saved(database, 'b')).goalId, 'swim');
      expect(await Stores.history.count(database), history);
      await go(tester, AppRoutes.vision);
      await tap(tester, onBoard('a'));
      await tap(tester, find.byTooltip('Edit'));
      expect(find.text('No goal'), findsOneWidget);
    });

    for (final size in [const Size(320, 568), const Size(1440, 900)]) {
      testWidgets('fits ${size.width} wide with large text', (tester) async {
        await pumpApp(
          tester,
          size: size,
          textScale: 2,
          database: await memoryDatabase(
            goals: testGoals,
            vision: [
              testNote('a', words: 'A long line ' * 12, goalId: 'read'),
              testPhoto('b', words: 'Why ' * 30, goalId: 'read', y: 0.9),
            ],
          ),
        );
        await go(tester, AppRoutes.goal('read'));
        await go(tester, AppRoutes.vision);
        await tester.ensureVisible(onBoard('a'));
        await tester.pumpAndSettle();
        await tap(tester, onBoard('a'));
        await tap(tester, find.byTooltip('Edit'));
        expect(tester.takeException(), null);
      });
    }

    testWidgets('a screen reader can select and move an item', (tester) async {
      final handle = tester.ensureSemantics();
      final database = await memoryDatabase(vision: [testNote('a')]);
      await pumpApp(tester, size: tall, database: database);
      await go(tester, AppRoutes.vision);
      expect(find.bySemanticsLabel('Note a, note'), findsOneWidget);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tap(tester, onBoard('a'));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      handle.dispose();
    });
  });
}
