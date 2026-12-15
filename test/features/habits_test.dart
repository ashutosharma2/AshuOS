import 'dart:io';

import 'package:ashuos/core/router/app_router.dart';
import 'package:ashuos/core/router/destinations.dart';
import 'package:ashuos/core/storage/app_database.dart';
import 'package:ashuos/core/storage/open_database_io.dart';
import 'package:ashuos/features/efforts/data/local_effort_repository.dart';
import 'package:ashuos/features/efforts/domain/effort.dart';
import 'package:ashuos/features/goals/data/local_goal_repository.dart';
import 'package:ashuos/features/habits/data/habit_record.dart';
import 'package:ashuos/features/habits/data/local_habit_repository.dart';
import 'package:ashuos/features/habits/domain/habit.dart';
import 'package:ashuos/features/habits/presentation/habit_form.dart';
import 'package:ashuos/features/history/data/history_store.dart';
import 'package:ashuos/features/history/domain/done_entry.dart';
import 'package:ashuos/features/plan/domain/day_plan.dart';
import 'package:ashuos/features/wake_up/domain/wake_up.dart';
import 'package:ashuos/shared/models/life_area.dart';
import 'package:ashuos/shared/utils/dates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast.dart' hide Finder;

import '../fixtures.dart';
import '../helpers.dart';

final monday = DateTime(2026, 11, 30);
final tuesday = DateTime(2026, 12);
final wednesday = DateTime(2026, 12, 2);
final thursday = testToday;

Future<Habit> saved(Database database, String id) async =>
    (await LocalHabitRepository(database).all()).singleWhere((h) => h.id == id);

Future<Map<String, DoneEntry>> historyIn(Database database) async => {
  for (final entry in await LocalHistoryRepository(database).all())
    entry.key: entry,
};

DayPlan dayWith(
  List<Habit> habits, {
  List<Effort> efforts = const [],
  DateTime? now,
}) => DayPlan(
  tasks: const [],
  goals: testGoals,
  efforts: efforts,
  habits: habits,
  history: const [],
  skipped: const {},
  now: now ?? testNow,
);

void main() {
  setUpAll(loadInter);

  group('the rules', () {
    test('it is for its planned days', () {
      final habit = testHabit('a'); // Mon, Tue, Thu, Sat
      expect(habit.weeklyTarget, 4);
      expect(habit.isForDay(thursday), isTrue);
      expect(habit.isForDay(wednesday), isFalse);
    });

    test('another day counts too, and a full week asks for nothing more', () {
      final full = testHabit('a', days: {1, 4}, doneOn: [monday, wednesday]);
      expect(full.targetMetInWeekOf(thursday), isTrue);
      expect(full.isForDay(thursday), isFalse);
      expect(full.isForDay(wednesday), isTrue, reason: 'it was done then');
      expect(
        full.isForDay(addDays7(thursday)),
        isTrue,
        reason: 'a new week starts again',
      );
    });

    test('only this week counts, and the same day counts once', () {
      final habit = testHabit(
        'a',
        doneOn: [DateTime(2026, 11, 29), monday, monday, thursday],
      );
      expect(habit.countInWeekOf(testNow), 2);
    });

    test('ticking and unticking keeps everything else', () {
      final habit = testHabit(
        'a',
        minutes: 30,
        steps: ['One', 'Two'],
        smallVersion: 'Tiny',
        effortId: 'x',
        doneOn: [monday],
      );
      final ticked = habit.ticked(testNow, testNow);
      expect(ticked.isDoneOn(thursday), isTrue);
      expect(habitToRecord(ticked.ticked(testNow, null)), habitToRecord(habit));
    });

    test('days read as words', () {
      expect(daysIn([6, 1]), 'Mon, Sat');
      expect(daysIn([1, 2, 3, 4, 5, 6, 7]), 'Every day');
    });

    test('a system’s week is the sum of its habits, and one does not make up '
        'for another', () {
      expect(weekNote([], testNow), 'No routine yet');
      expect(
        weekNote([
          testHabit('a', days: {1}, doneOn: [monday, tuesday, wednesday]),
          testHabit('b', days: {2, 4}),
        ], testNow),
        '1 of 3 this week',
      );
    });

    test('steps are lines, and not too many', () {
      expect(stepsIn('One\n\n  Two  \n'), ['One', 'Two']);
      expect(stepsProblem('One\nTwo'), isNull);
      expect(stepsProblem(''), isNull);
      expect(stepsProblem('a\n' * 7), 'That is 7 steps. Keep it to 6.');
      expect(stepsProblem('x' * 121), contains('Shorten it'));
    });
  });

  group('in the day', () {
    final practice = testEfforts[1];
    final habit = testHabit('swim', title: 'Swim', effortId: 'practice');

    test('a planned habit is on the list, and the brief starts with it', () {
      final day = dayWith([habit], efforts: [practice]);
      expect(day.routines.single.id, 'swim');
      expect(day.brief.title, 'Start with “Swim”');
      expect(day.brief.detail, '1 thing today.');
    });

    test('it counts towards a full day', () {
      final three = [for (var i = 0; i < 3; i++) testHabit('$i')];
      expect(dayWith(three).suggestions, isEmpty);
      expect(dayWith([three.first]).suggestions, isNotEmpty);
    });

    test('a stopped system and a finished goal rest', () {
      expect(
        dayWith([habit], efforts: [practice.ended(testNow)]).routines,
        isEmpty,
      );
      final finished = DayPlan(
        tasks: const [],
        goals: [testGoals[1].finished(testNow)],
        efforts: [practice],
        habits: [habit],
        history: const [],
        skipped: const {},
        now: testNow,
      );
      expect(finished.routines, isEmpty);
    });

    test('a goal with a routine is not asked for a first step', () {
      final goal = testGoals[1];
      DayPlan day(List<Habit> habits) => DayPlan(
        tasks: const [],
        goals: [goal],
        efforts: [practice],
        habits: habits,
        history: const [],
        skipped: const {},
        now: DateTime(2026, 12, 2, 8), // A day without the habit.
      );
      expect(day([]).suggestions.single, isA<StepSuggestion>());
      expect(day([habit]).suggestions, isEmpty);
    });

    test('the morning notification names it', () {
      final message = messageFor(
        dayWith([habit, testHabit('b', title: 'Stretch')], efforts: [practice]),
        testNow,
        showDetails: true,
      )!;
      expect(message.title, 'Start with “Swim”');
      expect(message.body, startsWith('Then “Stretch”.'));
    });
  });

  group('saving', () {
    late Database database;
    late LocalHabitRepository habits;
    setUp(() async {
      database = await memoryDatabase(goals: testGoals, efforts: testEfforts);
      habits = LocalHabitRepository(database);
    });
    tearDown(() => database.close());

    test('each day has its own place in the history, with the goal', () async {
      final habit = testHabit(
        'a',
        effortId: 'practice',
        minutes: 30,
        doneOn: [monday, thursday],
      );
      await habits.save(habit);
      var found = await historyIn(database);
      expect(
        found.keys,
        containsAll(['habit-a-2026-11-30', 'habit-a-2026-12-03']),
      );
      expect(found['habit-a-2026-11-30']!.goalId, 'swim');
      expect(found['habit-a-2026-11-30']!.minutes, 30);
      expect(habitDayOf(found['habit-a-2026-11-30']!), ('a', monday));

      await habits.save(habit.ticked(monday, null));
      found = await historyIn(database);
      expect(found.keys, contains('habit-a-2026-12-03'));
      expect(found.keys, isNot(contains('habit-a-2026-11-30')));
    });

    test('the history follows the system to another goal', () async {
      await habits.save(testHabit('a', effortId: 'practice', doneOn: [monday]));
      final old = testEfforts[1];
      await LocalEffortRepository(database).save(
        Effort(
          id: old.id,
          kind: old.kind,
          title: old.title,
          area: old.area,
          goalId: 'trek',
          createdAt: old.createdAt,
        ),
      );
      expect((await historyIn(database))['habit-a-2026-11-30']!.goalId, 'trek');
      await LocalGoalRepository(database).delete('trek');
      expect((await historyIn(database))['habit-a-2026-11-30']!.goalId, isNull);
      expect(await habits.all(), hasLength(1), reason: 'the system stays');
    });

    test('a system takes its habits with it, and the history stays', () async {
      await habits.save(testHabit('a', effortId: 'practice', doneOn: [monday]));
      await habits.save(testHabit('own'));
      await LocalEffortRepository(database).delete('practice');
      expect([for (final h in await habits.all()) h.id], ['own']);
      expect((await historyIn(database)).keys, contains('habit-a-2026-11-30'));
    });

    test('opening the app fills in missing days', () async {
      final habit = testHabit('a', effortId: 'practice', doneOn: [monday]);
      await Stores.habits.record('a').put(database, habitToRecord(habit));
      await fillHistory(database);
      expect((await historyIn(database))['habit-a-2026-11-30']!.goalId, 'swim');
    });

    test('on disk, it is still there after a restart', () async {
      final folder = await Directory.systemTemp.createTemp('ashuos_test');
      addTearDown(() => folder.delete(recursive: true));
      final file = File('${folder.path}/ashuos.db');
      final habit = testHabit(
        'a',
        minutes: 45,
        steps: ['One', 'Two'],
        smallVersion: 'Tiny',
        doneOn: [monday],
      );
      final first = await openDatabaseFile(file);
      await LocalHabitRepository(first).save(habit);
      await first.close();
      final second = await openDatabaseFile(file);
      expect(
        habitToRecord((await LocalHabitRepository(second).all()).single),
        habitToRecord(habit),
      );
      await second.close();
    });
  });

  testWidgets('a habit can be added to a system, ticked and kept', (
    tester,
  ) async {
    final database = await pumpApp(tester, size: tall);
    await go(tester, AppRoutes.effort('practice'));
    await tap(tester, find.text('Add habit'));
    await tester.enterText(field('Habit'), 'Swim laps');
    for (final day in ['Mon', 'Thu']) {
      await tap(tester, find.text(day));
    }
    await choose(tester, 'How long', '45 min');
    await tester.enterText(
      field('What you do each time'),
      'Warm up\nTen laps\nStretch',
    );
    await tester.enterText(field('On a hard day'), 'Two laps');
    await tap(tester, find.text('Add habit').last);

    expect(find.text('Mon, Thu. 45 min'), findsOneWidget);
    expect(find.text('2. Ten laps'), findsOneWidget);
    expect(find.text('Two laps'), findsOneWidget);
    expect(find.text('0 of 2 this week'), findsNWidgets(2));

    // It is Thursday, so Home has it, with the steps.
    await go(tester, Destination.home.path);
    expect(find.text('Routines'), findsOneWidget);
    expect(find.text('1. Warm up'), findsOneWidget);
    expect(find.text('Hard day? Two laps'), findsOneWidget);
    await tap(tester, tick('Swim laps'));
    expect(find.text('1. Warm up'), findsNothing, reason: 'it is done');

    await restart(tester, database);
    expect(find.textContaining('1 of 2 this week'), findsOneWidget);
    await go(tester, AppRoutes.history);
    expect(find.text('Swim laps'), findsOneWidget);
    final habit = (await LocalHabitRepository(database).all()).single;
    expect(habit.effortId, 'practice');
    expect(habit.area, LifeArea.physical, reason: 'taken from its system');
  });

  testWidgets('taking a day out of the history unticks it', (tester) async {
    final database = await pumpApp(
      tester,
      size: tall,
      database: await memoryDatabase(
        habits: [
          testHabit('a', title: 'Stretch', doneOn: [monday, thursday]),
        ],
      ),
    );
    await go(tester, AppRoutes.history);
    expect(find.text('Stretch'), findsNWidgets(2));
    await tap(tester, find.byTooltip('Take out Stretch').last);
    await tap(tester, find.text('Take out'));
    final habit = await saved(database, 'a');
    expect(habit.isDoneOn(monday), isFalse);
    expect(habit.isDoneOn(thursday), isTrue);
  });

  testWidgets('an earlier day can be ticked, and a later one cannot', (
    tester,
  ) async {
    final database = await pumpApp(
      tester,
      size: tall,
      database: await memoryDatabase(habits: [testHabit('a')]),
    );
    await go(tester, Destination.habits.path);
    expect(find.text('0 of 4 this week'), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('a-3')));
    await tap(tester, find.byKey(const ValueKey('a-5')));
    expect(find.text('1 of 4 this week'), findsOneWidget);
    final habit = await saved(database, 'a');
    expect(habit.doneOn, {wednesday: DateTime(2026, 12, 2, 12)});
  });

  testWidgets('editing a habit keeps the days it was done', (tester) async {
    final database = await pumpApp(
      tester,
      size: tall,
      database: await memoryDatabase(
        habits: [
          testHabit('a', title: 'Stretch', doneOn: [monday]),
        ],
      ),
    );
    await go(tester, Destination.habits.path);
    await tap(tester, find.byTooltip('Edit Stretch'));
    await tester.enterText(field('Habit'), 'Stretch well');
    await tap(tester, find.text('Save'));
    final habit = await saved(database, 'a');
    expect(habit.title, 'Stretch well');
    expect(habit.isDoneOn(monday), isTrue);
  });

  testWidgets('a habit needs a name, a day and an area', (tester) async {
    final database = await pumpApp(
      tester,
      size: tall,
      database: await memoryDatabase(),
    );
    await go(tester, Destination.habits.path);
    await tap(tester, find.text('Add habit'));
    await tap(tester, find.text('Add habit').last);
    expect(find.text('Give it a name.'), findsOneWidget);
    expect(find.text('Choose at least one day.'), findsOneWidget);
    expect(find.text('Choose an area of life.'), findsOneWidget);
    expect(await LocalHabitRepository(database).all(), isEmpty);
  });

  testWidgets('deleting says what stays', (tester) async {
    final database = await pumpApp(
      tester,
      size: tall,
      database: await memoryDatabase(
        habits: [
          testHabit('a', title: 'Stretch', doneOn: [monday]),
        ],
      ),
    );
    await go(tester, Destination.habits.path);
    await tap(tester, find.byTooltip('Edit Stretch'));
    await tap(tester, find.text('Delete habit'));
    expect(
      find.textContaining('Your history keeps the days you did it.'),
      findsOneWidget,
    );
    await tap(tester, find.text('Delete'));
    expect(await LocalHabitRepository(database).all(), isEmpty);
    expect((await historyIn(database)).keys, contains('habit-a-2026-11-30'));
  });

  group('the month grid', () {
    final habits = [
      testHabit('read', title: 'Read', doneOn: [monday, thursday]),
      Habit(
        id: 'run',
        title: 'Run',
        area: LifeArea.physical,
        days: const {3},
        createdAt: DateTime(2026, 11, 2),
        doneOn: {DateTime(2026, 11, 4): DateTime(2026, 11, 4, 8)},
      ),
      Habit(
        id: 'save',
        title: 'Note spending',
        area: LifeArea.financial,
        days: const {7},
        createdAt: DateTime(2026, 10, 1),
      ),
      Habit(
        id: 'think',
        title: 'Journal',
        area: LifeArea.intellect,
        days: const {1},
        createdAt: DateTime(2026, 10, 1),
      ),
    ];

    test('groups habits by area of life', () {
      expect(
        [for (final h in byArea(habits)) h.id],
        [
          'read', // physical, older
          'run', // physical
          'think', // intellect
          'save', // financial
        ],
      );
    });

    test('counts a month, and a month has its own days', () {
      expect(countInMonthOf(habits[0], testToday), 1);
      expect(countInMonthOf(habits[0], DateTime(2026, 11)), 1);
      expect(monthOf(testToday), hasLength(31));
      expect(monthOf(DateTime(2028, 2, 10)).last, DateTime(2028, 2, 29));
    });

    testWidgets('shows every habit, ticks a day, and goes back a month', (
      tester,
    ) async {
      final database = await pumpApp(
        tester,
        size: const Size(393, 2400),
        database: await memoryDatabase(habits: habits),
      );
      await go(tester, Destination.habits.path);
      await tap(tester, find.text('Month'));
      expect(find.text('December 2026'), findsOneWidget);
      for (final title in ['Read', 'Run', 'Journal', 'Note spending']) {
        expect(find.text(title), findsOneWidget);
      }
      expect(find.text('Thu 3'), findsOneWidget);
      expect(find.text('Thu 31'), findsOneWidget);
      // Grouped by area of life, from left to right.
      final across = [
        for (final title in ['Read', 'Run', 'Journal', 'Note spending'])
          tester.getCenter(find.text(title)).dx,
      ];
      expect(across, [...across]..sort());
      // There is no month after this one yet.
      await tap(tester, find.byTooltip('Month after'));
      expect(find.text('December 2026'), findsOneWidget);

      await tap(
        tester,
        find.byKey(ValueKey('save-grid-${DateTime(2026, 12, 2)}')),
      );
      expect((await saved(database, 'save')).isDoneOn(wednesday), isTrue);

      // A day still to come cannot be ticked.
      await tester.tap(
        find.byKey(ValueKey('save-grid-${DateTime(2026, 12, 9)}')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect((await saved(database, 'save')).doneOn, hasLength(1));

      await tap(tester, find.byTooltip('Month before'));
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('Mon 30'), findsOneWidget);
      expect(find.text('Thu 31'), findsNothing);
      await tap(tester, find.byTooltip('Month after'));
      expect(find.text('December 2026'), findsOneWidget);
    });

    testWidgets(
      'screen readers hear the habit, the day and whether it is done',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpApp(
          tester,
          size: const Size(393, 2400),
          database: await memoryDatabase(habits: habits),
        );
        await go(tester, Destination.habits.path);
        await tap(tester, find.text('Month'));
        expect(
          tester.getSemantics(
            find.byKey(ValueKey('read-grid-${DateTime(2026, 12, 3)}')),
          ),
          isSemantics(
            label: 'Read, Thursday, December 3, 2026, planned',
            isChecked: true,
            hasCheckedState: true,
            isButton: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      },
    );

    for (final size in [const Size(320, 568), const Size(1440, 900)]) {
      testWidgets('fits at ${size.width} wide with large text', (tester) async {
        await pumpApp(
          tester,
          size: size,
          textScale: 2,
          database: await memoryDatabase(
            habits: [
              for (var i = 0; i < 12; i++)
                testHabit('$i', title: 'A habit with quite a long name $i'),
            ],
          ),
        );
        await go(tester, Destination.habits.path);
        await tap(tester, find.text('Month'));
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('days are big enough to touch on a small phone', (tester) async {
    await pumpApp(
      tester,
      size: const Size(320, 900),
      database: await memoryDatabase(habits: [testHabit('a')]),
    );
    await go(tester, Destination.habits.path);
    final size = tester.getSize(find.byKey(const ValueKey('a-1')));
    expect(size.height, greaterThanOrEqualTo(44));
    // Seven days share a 320-wide screen, so each is narrower than 44.
    expect(size.width, greaterThanOrEqualTo(34));
  });

  for (final size in [const Size(320, 568), const Size(1440, 900)]) {
    testWidgets('routines fit at ${size.width} wide with large text', (
      tester,
    ) async {
      await pumpApp(
        tester,
        size: size,
        textScale: 2,
        database: await memoryDatabase(
          goals: testGoals,
          efforts: testEfforts,
          habits: [
            testHabit(
              'a',
              title: 'Swim as many laps as feels right today',
              effortId: 'practice',
              minutes: 95,
              steps: ['Warm up slowly for five minutes', 'Swim'],
              smallVersion: 'Two laps',
            ),
          ],
        ),
      );
      for (final path in [
        Destination.home.path,
        Destination.habits.path,
        AppRoutes.effort('practice'),
      ]) {
        await go(tester, path);
        expect(tester.takeException(), isNull, reason: path);
      }
      await tap(tester, find.text('Add habit'));
      expect(tester.takeException(), isNull);
    });
  }
}

DateTime addDays7(DateTime day) => DateTime(day.year, day.month, day.day + 7);
