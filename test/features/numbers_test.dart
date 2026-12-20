import 'package:ashuos/core/router/app_router.dart';
import 'package:ashuos/core/storage/app_database.dart';
import 'package:ashuos/features/numbers/data/measure_record.dart';
import 'package:ashuos/features/numbers/domain/measure.dart';
import 'package:ashuos/features/numbers/presentation/number_chart.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast.dart' hide Finder;

import '../fixtures.dart';
import '../helpers.dart';

DateTime ago(int days) => DateTime(2026, 12, 3 - days);

Future<Measure> saved(Database database, String id) async =>
    measureFromRecord(id, (await Stores.numbers.record(id).get(database))!);

void main() {
  group('a number', () {
    test('has one value a day, in order, whatever the time', () {
      final number = testNumber('a', daysAgo: {1: 80, 5: 82})
          .withValue(DateTime(2026, 12, 2, 21), 79.5)
          .withValue(DateTime(2026, 11, 20, 7), 83);
      expect(
        [for (final entry in number.entries) (entry.day, entry.value)],
        [(DateTime(2026, 11, 20), 83.0), (ago(5), 82.0), (ago(1), 79.5)],
      );
      expect(number.latest!.value, 79.5);
      expect(number.withValue(ago(1), null).latest!.value, 82);
      expect(testNumber('a').latest, null);
    });

    test('the average looks back a week, over the days that have a value', () {
      final number = testNumber('a', daysAgo: {0: 70, 2: 73, 6: 76, 7: 1000});
      expect(number.averageOn(ago(0)), 73);
      expect(number.averageOn(ago(1)), closeTo(1149 / 3, 0.001));
      expect(number.averageOn(ago(20)), null);
    });

    test('its change is against a value at least a week before', () {
      expect(testNumber('a', daysAgo: {0: 70, 6: 72}).change, null);
      final week = testNumber('a', daysAgo: {0: 78.4, 7: 79.1, 12: 90});
      expect(week.change, (by: -0.7, days: 7));
      final gap = testNumber('a', daysAgo: {0: 70, 3: 71, 30: 75});
      expect(gap.change, (by: -5, days: 30));
      expect(testNumber('a').change, null);
    });

    test('what is left to the target counts from either side', () {
      double? left(double target, double value) =>
          testNumber('a', target: target, daysAgo: {0: value}).toTarget;
      expect(left(75, 78.4), 3.4);
      expect(left(1000, 600), 400);
      expect(left(75, 75), 0);
      expect(testNumber('a', daysAgo: {0: 5}).toTarget, null);
      expect(testNumber('a', target: 5).toTarget, null);
    });

    test('is read the way people write it', () {
      for (final (text, value) in [
        ('72.5', 72.5),
        (' 72,5 ', 72.5),
        ('1,250', 1250.0),
        ('1,00,000', 100000.0),
        ('1,250.75', 1250.75),
        ('1 250', 1250.0),
        ('.5', 0.5),
        ('80.', 80.0),
        ('-3', -3.0),
        ('−3', -3.0),
        ('72.456', 72.46),
        ('0', 0.0),
      ]) {
        expect(readNumber(text), value, reason: text);
      }
      for (final text in ['', 'abc', '7 kg', '1.2.3', '--2', '9999999999']) {
        expect(readNumber(text), null, reason: text);
        expect(numberProblem(text), isNotNull, reason: text);
      }
      expect(numberProblem(' ', isOptional: true), null);
      expect(numberProblem('x', isOptional: true), isNotNull);
    });

    test('a unit is short', () {
      expect(unitProblem('kg'), null);
      expect(unitProblem('a' * 12), null);
      expect(unitProblem('a' * 13), isNotNull);
    });

    test('a record keeps everything', () {
      final number = testNumber(
        'a',
        goalId: 'swim',
        target: 75,
        daysAgo: {0: 78.4, 3: 79},
      );
      final record = measureToRecord(number);
      expect(measureToRecord(measureFromRecord('a', record)), record);
      expect((record['values']! as Map).keys, ['2026-11-30', '2026-12-03']);
    });
  });

  test('the steps beside the graph are round and hold every value', () {
    expect(roundSteps(78.2, 81.7), [78, 80, 82]);
    expect(roundSteps(0, 1000), [0, 500, 1000]);
    expect(roundSteps(5, 5), [5, 5.5]);
    expect(roundSteps(0, 0), isNotEmpty);
    for (final (low, high) in [
      (0.1, 0.14),
      (-5.0, 12.0),
      (80.0, 80.0),
      (99.99, 100.01),
      (3.0, 900000.0),
    ]) {
      final steps = roundSteps(low, high);
      expect(steps.first, lessThanOrEqualTo(low + 1e-9));
      expect(steps.last, greaterThanOrEqualTo(high - 1e-9));
      expect(steps.length, inInclusiveRange(2, 6), reason: '$low $high');
      expect(steps.last, greaterThan(steps.first));
    }
  });

  group('on the screen', () {
    Future<void> openNumbers(WidgetTester tester) async {
      await go(tester, '/habits');
      await tap(tester, find.text('Numbers'));
    }

    testWidgets('a number is added, written down, and kept', (tester) async {
      final database = await pumpApp(tester, size: tall);
      await openNumbers(tester);
      expect(find.text('No numbers yet'), findsOneWidget);
      await tap(tester, find.text('Add number'));
      await tap(tester, find.text('Add number').last);
      expect(find.text('Give it a name.'), findsOneWidget);
      await tester.enterText(field('Name'), 'Weight');
      await tester.enterText(field('Unit'), 'kg');
      await tester.enterText(field('Target'), 'less');
      await tap(tester, find.text('Add number').last);
      expect(find.textContaining('Write a number'), findsOneWidget);
      await tester.enterText(field('Target'), '75');
      await tap(tester, find.text('Add number').last);

      expect(find.text('Nothing written down yet'), findsOneWidget);
      await tap(tester, find.text('Add value'));
      await tester.enterText(field('Value in kg'), '78,4');
      await tap(tester, find.text('Save'));
      expect(find.text('78.4 kg'), findsNWidgets(2));
      expect(find.text('3.4 kg to your target of 75 kg'), findsOneWidget);
      expect(find.textContaining('Add a value on another day'), findsOneWidget);

      await restart(tester, database);
      await openNumbers(tester);
      expect(find.text('78.4 kg'), findsOneWidget);
      expect(find.text('Add today’s value'), findsNothing);
    });

    testWidgets('a value can be changed and removed', (tester) async {
      final database = await memoryDatabase(
        numbers: [
          testNumber('a', daysAgo: {0: 78, 1: 79}),
        ],
      );
      await pumpApp(tester, size: tall, database: database);
      await go(tester, AppRoutes.number('a'));
      await tap(tester, find.text('Yesterday'));
      expect(
        tester.widget<TextField>(field('Value in kg')).controller!.text,
        '79',
      );
      await tester.enterText(field('Value in kg'), '80.25');
      await tap(tester, find.text('Save'));
      expect((await saved(database, 'a')).values[ago(1)], 80.25);

      await tap(tester, find.text('Yesterday'));
      await tap(tester, find.text('Remove value'));
      expect((await saved(database, 'a')).values, {ago(0): 78.0});
    });

    testWidgets('a day that has a value shows it, and no day is ahead', (
      tester,
    ) async {
      final database = await memoryDatabase(
        numbers: [
          testNumber('a', daysAgo: {1: 79}),
        ],
      );
      await pumpApp(tester, size: tall, database: database);
      await go(tester, AppRoutes.number('a'));
      await tap(tester, find.text('Add value'));
      await tester.enterText(field('Value in kg'), '77');
      await tap(tester, find.text('Dec 3, 2026').last);
      await tap(tester, find.text('2'));
      await tap(tester, find.text('OK'));
      expect(
        tester.widget<TextField>(field('Value in kg')).controller!.text,
        '79',
      );
      await tap(tester, find.text('Dec 2, 2026').last);
      await tap(tester, find.text('4'));
      await tap(tester, find.text('OK'));
      expect(find.text('Choose today or earlier.'), findsOneWidget);
      await tester.enterText(field('Value in kg'), '70');
      await tap(tester, find.text('Save'));
      expect((await saved(database, 'a')).values, {ago(1): 79.0});
    });

    testWidgets('the graph reads the day that is pointed at', (tester) async {
      await pumpApp(
        tester,
        size: tall,
        database: await memoryDatabase(
          numbers: [
            testNumber('a', daysAgo: {0: 78, 15: 80, 60: 90}),
          ],
        ),
      );
      await go(tester, AppRoutes.number('a'));
      final chart = find.byType(NumberChart);
      Finder reads(String text) =>
          find.descendant(of: chart, matching: find.text(text));
      expect(reads('78 kg'), findsOneWidget);

      final plot = tester.getRect(
        find.descendant(of: chart, matching: find.byType(MouseRegion)).first,
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: plot.center);
      await mouse.moveTo(plot.center + const Offset(3, 0));
      await tester.pumpAndSettle();
      expect(reads('80 kg'), findsOneWidget);
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(reads('78 kg'), findsOneWidget);

      await tap(tester, find.text('90 days'));
      await tester.tapAt(plot.centerLeft + const Offset(40, 0));
      await tester.pumpAndSettle();
      expect(reads('90 kg'), findsOneWidget);
    });

    testWidgets('a long time without values is explained', (tester) async {
      await pumpApp(
        tester,
        size: tall,
        database: await memoryDatabase(
          numbers: [
            testNumber('a', daysAgo: {100: 80, 110: 82}),
          ],
        ),
      );
      await go(tester, AppRoutes.number('a'));
      expect(find.textContaining('No values in this time'), findsOneWidget);
      await tap(tester, find.text('All'));
      expect(find.textContaining('No values in this time'), findsNothing);
      expect(find.text('−2 kg in 10 days'), findsOneWidget);
    });

    testWidgets('it shows on its goal, changes no progress, and stays', (
      tester,
    ) async {
      final database = await memoryDatabase(
        goals: testGoals,
        numbers: [
          testNumber('a', title: 'Longest swim', goalId: 'swim'),
          testNumber('b', title: 'Weight', goalId: 'read'),
        ],
      );
      final history = await Stores.history.count(database);
      await pumpApp(tester, size: tall, database: database);
      await go(tester, AppRoutes.goal('swim'));
      expect(find.text('Weight'), findsNothing);
      await tap(tester, find.text('Add today’s value'));
      await tester.enterText(field('Value in kg'), '1500');
      await tap(tester, find.text('Save'));
      expect(find.text('1,500 kg'), findsOneWidget);
      expect(find.text('1 of 2 milestones'), findsOneWidget);
      expect(await Stores.history.count(database), history);

      await tap(tester, find.text('Edit goal'));
      await tap(tester, find.text('Delete goal'));
      await tap(tester, find.text('Delete'));
      expect((await saved(database, 'a')).goalId, null);
      expect((await saved(database, 'a')).values, hasLength(1));
      expect((await saved(database, 'b')).goalId, 'read');
    });

    testWidgets('a new name and no target keep every value', (tester) async {
      final database = await memoryDatabase(
        numbers: [
          testNumber('a', target: 75, daysAgo: {0: 78, 1: 79}),
        ],
      );
      await pumpApp(tester, size: tall, database: database);
      await go(tester, AppRoutes.number('a'));
      await tap(tester, find.text('Edit number'));
      await tester.enterText(field('Name'), 'Weight');
      await tester.enterText(field('Target'), '');
      await tap(tester, find.text('Save'));
      final after = await saved(database, 'a');
      expect(after.title, 'Weight');
      expect(after.target, null);
      expect(after.values, {ago(0): 78.0, ago(1): 79.0});
      expect(after.createdAt, DateTime(2026, 11, 1, 9));
    });

    testWidgets('deleting asks first, and goes back', (tester) async {
      final database = await memoryDatabase(
        numbers: [
          testNumber('a', daysAgo: {0: 78, 1: 79}),
        ],
      );
      await pumpApp(tester, size: tall, database: database);
      await go(tester, AppRoutes.number('a'));
      await tap(tester, find.text('Edit number'));
      await tap(tester, find.text('Delete number'));
      expect(find.textContaining('its 2 values'), findsOneWidget);
      await tap(tester, find.text('Delete'));
      expect(await Stores.numbers.count(database), 0);
      expect(find.text('Add habit'), findsOneWidget);
    });

    testWidgets('a number that is gone is explained', (tester) async {
      await pumpApp(tester, size: tall);
      await go(tester, AppRoutes.number('nothing'));
      expect(find.text('This number is not here'), findsOneWidget);
    });

    testWidgets('earlier values open in steps', (tester) async {
      await pumpApp(
        tester,
        size: const Size(393, 3000),
        database: await memoryDatabase(
          numbers: [
            testNumber(
              'a',
              daysAgo: {for (var i = 0; i < 20; i++) i: 50.0 + i},
            ),
          ],
        ),
      );
      await go(tester, AppRoutes.number('a'));
      expect(find.text('69 kg'), findsNothing);
      await tap(tester, find.text('Show earlier values'));
      expect(find.text('69 kg'), findsOneWidget);
      expect(find.text('Show earlier values'), findsNothing);
    });

    for (final size in [const Size(320, 568), const Size(1440, 900)]) {
      testWidgets('fits ${size.width} wide with large text', (tester) async {
        await pumpApp(
          tester,
          size: size,
          textScale: 2,
          database: await memoryDatabase(
            numbers: [
              testNumber(
                'a',
                title: 'A number with quite a long name',
                unit: 'kilometres',
                target: 999999999,
                daysAgo: {0: -123456789.25, 1: 0, 9: 999999999},
              ),
            ],
          ),
        );
        await openNumbers(tester);
        await go(tester, AppRoutes.number('a'));
        await tap(tester, find.text('Add value'));
        expect(tester.takeException(), null);
      });
    }

    testWidgets('a screen reader gets the graph in words', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        size: tall,
        database: await memoryDatabase(
          numbers: [
            testNumber('a', target: 75, daysAgo: {0: 78, 5: 80}),
          ],
        ),
      );
      await go(tester, AppRoutes.number('a'));
      expect(
        find.bySemanticsLabel(
          RegExp('from .*Nov 28.* to .*Dec 3.*80 kg to 78'),
        ),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });
}
