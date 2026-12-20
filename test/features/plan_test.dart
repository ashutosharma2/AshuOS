import 'package:ashuos/core/router/destinations.dart';
import 'package:ashuos/features/efforts/domain/effort.dart';
import 'package:ashuos/features/goals/domain/goal.dart';
import 'package:ashuos/features/habits/domain/habit.dart';
import 'package:ashuos/features/history/domain/done_entry.dart';
import 'package:ashuos/features/plan/data/local_skip_repository.dart';
import 'package:ashuos/features/plan/domain/day_plan.dart';
import 'package:ashuos/features/plan/presentation/plan_providers.dart';
import 'package:ashuos/features/tasks/data/local_task_repository.dart';
import 'package:ashuos/features/tasks/domain/task.dart';
import 'package:ashuos/shared/models/life_area.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, Size, SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast.dart' hide Finder;

import '../fixtures.dart';
import '../helpers.dart';

Goal goal(
  String id, {
  int daysOld = 0,
  int? dueIn,
  List<Milestone> milestones = const [],
  bool done = false,
}) => Goal(
  id: id,
  title: 'Goal $id',
  area: LifeArea.physical,
  createdAt: testToday.subtract(Duration(days: daysOld)),
  targetDate: dueIn == null ? null : DateTime(2026, 12, 3 + dueIn),
  milestones: milestones,
  completedAt: done ? testNow : null,
);

Effort project(String id, {String? goalId, int? dueIn, bool done = false}) =>
    Effort(
      id: id,
      kind: EffortKind.project,
      title: 'Project $id',
      area: LifeArea.career,
      goalId: goalId,
      targetDate: dueIn == null ? null : DateTime(2026, 12, 3 + dueIn),
      createdAt: testToday,
      endedAt: done ? testNow : null,
    );

DayPlan plan({
  List<Task> tasks = const [],
  List<Goal> goals = const [],
  List<Effort> efforts = const [],
  List<Habit> habits = const [],
  List<DoneEntry> history = const [],
  Set<String> skipped = const {},
}) => DayPlan(
  tasks: tasks,
  goals: goals,
  efforts: efforts,
  habits: habits,
  history: history,
  skipped: skipped,
  now: testNow,
);

List<String> keys(DayPlan plan) => [for (final s in plan.suggestions) s.key];

void main() {
  setUpAll(loadInter);

  group('what is suggested', () {
    test('nothing to choose from means no suggestions', () {
      expect(plan().suggestions, isEmpty);
      expect(plan().hasNothing, isTrue);
    });

    test('the strongest reason comes first, and each one says why', () {
      final found = plan(
        goals: [goal('slow', daysOld: 9), goal('new')],
        efforts: [project('site', dueIn: 6)],
        tasks: [
          testTask('loose'),
          testTask('next', goalId: 'new'),
          testTask('quiet', goalId: 'slow'),
          testTask('due', effortId: 'site'),
          testTask('marked', isPriority: true),
        ],
      );
      expect(keys(found), ['task-marked', 'task-due', 'task-quiet']);
      expect(
        [for (final s in found.suggestions) s.reason],
        [
          'You marked this to do first.',
          '“Project site” is due in 6 days.',
          '“Goal slow” has been quiet for 9 days.',
        ],
      );
      expect(
        [for (final task in found.anyDay) task.id],
        ['loose', 'next'],
        reason: 'suggested tasks are not listed twice',
      );
    });

    test('weaker reasons are used when there is room', () {
      final found = plan(
        goals: [goal('new')],
        tasks: [
          testTask('loose'),
          testTask('next', goalId: 'new'),
        ],
      );
      expect(
        [for (final s in found.suggestions) s.reason],
        ['Next for “Goal new”.', 'On your list for any day.'],
      );
    });

    test('a deadline reads like a person would say it', () {
      for (final (days, words) in [
        (-3, 'was due 3 days ago'),
        (-1, 'was due yesterday'),
        (0, 'is due today'),
        (1, 'is due tomorrow'),
        (14, 'is due in 14 days'),
      ]) {
        final found = plan(
          efforts: [project('p', dueIn: days)],
          tasks: [testTask('a', effortId: 'p')],
        );
        expect(found.suggestions.single.reason, '“Project p” $words.');
      }
    });

    test('a deadline far away is no reason yet', () {
      final found = plan(
        efforts: [project('p', dueIn: 15)],
        tasks: [testTask('a', effortId: 'p')],
      );
      expect(found.suggestions.single.reason, 'On your list for any day.');
    });

    test('the nearer deadline counts, of the project or the goal', () {
      final found = plan(
        goals: [goal('g', dueIn: 2)],
        efforts: [project('p', goalId: 'g', dueIn: 9)],
        tasks: [testTask('a', goalId: 'g', effortId: 'p')],
      );
      expect(found.suggestions.single.reason, '“Goal g” is due in 2 days.');
    });

    test('a full day gets no suggestions, even once it is done', () {
      final planned = [
        for (var i = 0; i < 3; i++) testTask('$i', day: testToday),
      ];
      expect(plan(tasks: [...planned, testTask('x')]).suggestions, isEmpty);
      expect(
        plan(
          tasks: [
            for (final task in planned) task.finished(testNow),
            testTask('x'),
          ],
        ).suggestions,
        isEmpty,
      );
    });

    test('suggestions fill up to three, counting what is done today', () {
      final found = plan(
        tasks: [
          testTask('planned', day: testToday),
          testTask('done', completedAt: testNow),
          for (var i = 0; i < 4; i++) testTask('$i'),
        ],
      );
      expect(found.suggestions, hasLength(1));
    });

    test('tasks with a later day wait for it', () {
      final found = plan(tasks: [testTask('a', day: DateTime(2026, 12, 4))]);
      expect(found.suggestions, isEmpty);
    });

    test('nothing comes from a finished goal or an ended project', () {
      final found = plan(
        goals: [goal('g', done: true)],
        efforts: [project('p', done: true)],
        tasks: [
          testTask('a', goalId: 'g'),
          testTask('b', effortId: 'p'),
        ],
      );
      expect(found.suggestions, isEmpty);
    });

    test('goals take turns before any gets a second place', () {
      final found = plan(
        goals: [goal('a'), goal('b')],
        tasks: [
          testTask('a1', goalId: 'a'),
          testTask('a2', goalId: 'a', createdMinute: 1),
          testTask('b1', goalId: 'b', createdMinute: 2),
        ],
      );
      expect(keys(found), ['task-a1', 'task-b1', 'task-a2']);
    });

    test('deadlines never crowd out a quiet goal', () {
      final efforts = [for (var i = 0; i < 4; i++) project('$i', dueIn: i)];
      final goals = [goal('slow', daysOld: 30)];
      final urgent = [
        for (var i = 0; i < 4; i++) testTask('$i', effortId: '$i'),
      ];
      final quiet = testTask('quiet', goalId: 'slow');

      expect(
        keys(plan(efforts: efforts, goals: goals, tasks: [...urgent, quiet])),
        ['task-0', 'task-1', 'task-quiet'],
      );
      // Accepting the first two must not push the quiet one away.
      expect(
        keys(
          plan(
            efforts: efforts,
            goals: goals,
            tasks: [
              urgent[0].plannedFor(testToday),
              urgent[1].plannedFor(testToday),
              urgent[2],
              urgent[3],
              quiet,
            ],
          ),
        ),
        ['task-quiet'],
      );
      // Once the quiet goal is in the plan, the rest can be urgent.
      expect(
        keys(
          plan(
            efforts: efforts,
            goals: goals,
            tasks: [...urgent, quiet.plannedFor(testToday)],
          ),
        ),
        ['task-0', 'task-1'],
      );
    });

    test('finishing something for a goal means it is not quiet', () {
      final goals = [goal('g', daysOld: 30)];
      final tasks = [testTask('a', goalId: 'g')];
      DoneEntry entry(int daysAgo) => DoneEntry(
        kind: DoneKind.task,
        id: 'x$daysAgo',
        title: 'X',
        at: DateTime(2026, 12, 3 - daysAgo, 12),
        goalId: 'g',
      );
      String reason(List<DoneEntry> history) => plan(
        goals: goals,
        tasks: tasks,
        history: history,
      ).suggestions.single.reason;

      expect(reason([]), '“Goal g” has been quiet for 30 days.');
      expect(reason([entry(20), entry(7)]), contains('quiet for 7 days'));
      expect(reason([entry(6), entry(20)]), 'Next for “Goal g”.');
    });

    test('a goal with nothing to do next asks for one step', () {
      final found = plan(goals: [goal('a', daysOld: 8), goal('b')]);
      expect(keys(found), ['step-a'], reason: 'one a day is enough');
      expect(
        found.suggestions.single.reason,
        'Quiet for 8 days, with nothing to do next.',
      );
      expect(
        plan(goals: [goal('b')]).suggestions.single.reason,
        'This goal has nothing to do next.',
      );
    });

    test('a goal with a task for later, or every milestone reached, does not '
        'ask', () {
      expect(
        plan(
          goals: [goal('a')],
          tasks: [testTask('t', goalId: 'a', day: DateTime(2026, 12, 9))],
        ).suggestions,
        isEmpty,
      );
      expect(
        plan(
          goals: [
            goal(
              'a',
              milestones: [
                Milestone(id: 'm', title: 'M', completedAt: testNow),
              ],
            ),
          ],
        ).suggestions,
        isEmpty,
      );
    });

    test('a skipped suggestion makes room for the next one', () {
      final tasks = [
        for (var i = 0; i < 4; i++) testTask('$i', createdMinute: i),
      ];
      expect(keys(plan(tasks: tasks)), ['task-0', 'task-1', 'task-2']);
      final skipped = plan(tasks: tasks, skipped: {'task-1'});
      expect(keys(skipped), ['task-0', 'task-2', 'task-3']);
      expect([for (final task in skipped.anyDay) task.id], ['1']);
    });

    test('the order things were saved in makes no difference', () {
      final tasks = [for (var i = 0; i < 9; i++) testTask('$i')];
      final goals = [goal('a', daysOld: 9), goal('b', daysOld: 9)];
      expect(
        keys(plan(tasks: tasks, goals: goals)),
        keys(
          plan(tasks: tasks.reversed.toList(), goals: goals.reversed.toList()),
        ),
      );
    });
  });

  group('the brief', () {
    (String, String) brief(DayPlan plan) =>
        (plan.brief.title, plan.brief.detail);

    test('says where to start, and how much there is', () {
      expect(
        brief(
          plan(
            tasks: [
              testTask('later', day: testToday, minutes: 20),
              testTask('now', day: testToday, minutes: 45, isPriority: true),
            ],
          ),
        ),
        ('Start with “Task now”', '2 things today, about 1 h 5 min.'),
      );
    });

    test('is honest about missing estimates', () {
      expect(
        brief(plan(tasks: [testTask('a', day: testToday)])).$2,
        '1 thing today.',
      );
      expect(
        brief(
          plan(
            tasks: [
              testTask('a', day: testToday),
              testTask('b', day: testToday, minutes: 15),
            ],
          ),
        ).$2,
        '2 things today, at least 15 min.',
      );
    });

    test('moves on as things get done', () {
      final a = testTask('a', day: testToday, minutes: 10);
      final b = testTask('b', day: testToday, minutes: 20);
      expect(brief(plan(tasks: [a.finished(testNow), b])), (
        'Start with “Task b”',
        '1 of 2 done. About 20 min left.',
      ));
      expect(brief(plan(tasks: [a.finished(testNow), b.finished(testNow)])), (
        'That is everything for today',
        'All 2 done.',
      ));
    });

    test('an empty day is never a reproach', () {
      expect(brief(plan(tasks: [testTask('a')])), (
        'Nothing is planned for today yet',
        'This would help the most. You decide.',
      ));
      expect(
        brief(plan(tasks: [testTask('a'), testTask('b')])).$2,
        'These would help the most. You decide.',
      );
      expect(brief(plan(tasks: [testTask('a')], skipped: {'task-a'})), (
        'Nothing is planned for today',
        'Enjoy the space, or add something.',
      ));
    });
  });

  test('skips are kept for their own day only', () async {
    final skips = LocalSkipRepository(await memoryDatabase());
    final tomorrow = DateTime(2026, 12, 4);
    await skips.skip(testToday, 'task-a');
    await skips.skip(testToday, 'task-b');
    await skips.skip(testToday, 'task-a');
    expect(await skips.skippedOn(testToday), {'task-a', 'task-b'});
    expect(await skips.skippedOn(tomorrow), isEmpty);
    await skips.unskip(testToday, 'task-a');
    expect(await skips.skippedOn(testToday), {'task-b'});
    await skips.skip(tomorrow, 'task-c');
    expect(await skips.skippedOn(tomorrow), {'task-c'});
    expect(await skips.skippedOn(testToday), isEmpty);
  });

  testWidgets('accepting a suggestion plans it, and it stays planned', (
    tester,
  ) async {
    final database = await pumpApp(
      tester,
      size: tall,
      database: await memoryDatabase(
        tasks: [testTask('a', title: 'Call the library', minutes: 10)],
      ),
    );
    expect(find.text('Nothing is planned for today yet'), findsOneWidget);
    expect(find.text('Suggested for today'), findsOneWidget);
    expect(find.text('On your list for any day.'), findsOneWidget);
    expect(
      (await LocalTaskRepository(database).all()).single.day,
      isNull,
      reason: 'a suggestion changes nothing by itself',
    );

    await tap(tester, find.text('Add to today'));
    expect(find.text('Start with “Call the library”'), findsOneWidget);
    expect(find.text('1 thing today, about 10 min.'), findsOneWidget);
    expect(find.text('Suggested for today'), findsNothing);

    await restart(tester, database);
    expect(find.text('Start with “Call the library”'), findsOneWidget);
    expect((await LocalTaskRepository(database).all()).single.day, testToday);
  });

  testWidgets('a skipped suggestion stays away today, and comes back '
      'tomorrow', (tester) async {
    var now = testNow;
    final database = await memoryDatabase(
      tasks: [testTask('a', title: 'Call the library')],
    );
    await pumpApp(tester, size: tall, database: database, clock: () => now);
    await tap(tester, find.text('Not today'));
    expect(find.text('Suggested for today'), findsNothing);
    expect(find.text('Call the library'), findsOneWidget, reason: 'any day');

    await restart(tester, database);
    expect(find.text('Suggested for today'), findsNothing);

    now = DateTime(2026, 12, 4, 7);
    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, size: tall, database: database, clock: () => now);
    expect(find.text('Suggested for today'), findsOneWidget);
  });

  testWidgets('a goal with nothing to do next gets a first step', (
    tester,
  ) async {
    final database = await pumpApp(
      tester,
      size: tall,
      database: await memoryDatabase(goals: [testGoals[2]]),
    );
    expect(
      find.text('Quiet for 30 days, with nothing to do next.'),
      findsOneWidget,
    );
    await tap(tester, find.text('Add a first step'));
    await tester.enterText(field('What needs doing'), 'Read about the route');
    await tap(tester, find.text('Add task').last);
    expect(find.text('Start with “Read about the route”'), findsOneWidget);
    final task = (await LocalTaskRepository(database).all()).single;
    expect(task.goalId, 'trek');
    expect(task.day, testToday);
  });

  testWidgets('the morning shows a new day without restarting', (tester) async {
    var now = DateTime(2026, 12, 3, 23, 59, 30);
    await pumpApp(
      tester,
      size: tall,
      clock: () => now,
      database: await memoryDatabase(
        tasks: [testTask('a', title: 'Pack a bag', day: DateTime(2026, 12, 4))],
      ),
    );
    expect(find.text('Thursday, December 3, 2026'), findsOneWidget);
    expect(find.text('Start with “Pack a bag”'), findsNothing);

    now = DateTime(2026, 12, 4, 7);
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(find.text('Good morning'), findsOneWidget);
    expect(find.text('Friday, December 4, 2026'), findsOneWidget);
    expect(find.text('Start with “Pack a bag”'), findsOneWidget);
  });

  testWidgets('coming back to the app looks at the time again', (tester) async {
    var now = DateTime(2026, 12, 3, 9);
    await pumpApp(tester, size: tall, clock: () => now);
    expect(find.text('Good morning'), findsOneWidget);
    now = DateTime(2026, 12, 3, 19);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text('Good evening'), findsOneWidget);
  });

  testWidgets('a skip that cannot be saved says so, and changes nothing', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: tall,
      database: await memoryDatabase(tasks: [testTask('a')]),
      overrides: [skipRepositoryProvider.overrideWith((ref) => _StuckSkips())],
    );
    await tap(tester, find.text('Not today'));
    expect(find.text('Could not save that. Try again.'), findsOneWidget);
    expect(find.text('Suggested for today'), findsOneWidget);
  });

  test('a closed day suggests nothing, and keeps what is planned', () {
    final tasks = [testTask('a', day: testToday), testTask('b')];
    expect(keys(plan(tasks: tasks)), ['task-b']);
    final closed = plan(tasks: tasks, skipped: {wholeDay});
    expect(closed.suggestions, isEmpty);
    expect(closed.open, ['Task a']);
    expect([for (final task in closed.anyDay) task.id], ['b']);
  });

  group('moving the rest to tomorrow', () {
    final days = {
      'late': DateTime(2026, 12, 1),
      'now': testToday,
      'done': testToday,
      'next': DateTime(2026, 12, 8),
      'any': null,
    };
    Future<Database> start(WidgetTester tester, {bool stuck = false}) async {
      final database = await memoryDatabase(
        tasks: [
          testTask('late', day: days['late']),
          testTask('now', day: days['now'], isPriority: true),
          testTask('done', day: days['done'], completedAt: testNow),
          testTask('next', day: days['next']),
          testTask('any'),
        ],
      );
      await pumpApp(
        tester,
        size: tall,
        database: database,
        overrides: [
          if (stuck)
            skipRepositoryProvider.overrideWith((ref) => _StuckSkips()),
        ],
      );
      return database;
    }

    Future<Map<String, DateTime?>> saved(Database database) async => {
      for (final task in await LocalTaskRepository(database).all())
        task.id: task.day,
    };

    testWidgets('moves only what is left, and suggests nothing else', (
      tester,
    ) async {
      final database = await start(tester);
      await tap(tester, find.text('Move the rest to tomorrow'));
      final tomorrow = DateTime(2026, 12, 4);
      expect(await saved(database), {
        ...days,
        'late': tomorrow,
        'now': tomorrow,
      });
      expect(find.text('2 tasks moved to tomorrow.'), findsOneWidget);
      expect(find.text('That is everything for today'), findsOneWidget);
      expect(find.text('Suggested for today'), findsNothing);
      expect(find.text('Move the rest to tomorrow'), findsNothing);

      await restart(tester, database);
      expect(find.text('Suggested for today'), findsNothing);
    });

    testWidgets('can be undone', (tester) async {
      final database = await start(tester);
      await tap(tester, find.text('Move the rest to tomorrow'));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tap(tester, find.text('Undo'));
      expect(await saved(database), days);
      expect(await LocalSkipRepository(database).skippedOn(testToday), isEmpty);
      expect(find.text('Move the rest to tomorrow'), findsOneWidget);
    });

    testWidgets('moves nothing when it cannot be saved', (tester) async {
      final database = await start(tester, stuck: true);
      await tap(tester, find.text('Move the rest to tomorrow'));
      expect(find.text('Could not save that. Try again.'), findsOneWidget);
      expect(await saved(database), days);
    });
  });

  testWidgets('screen readers hear a suggestion and why', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(
      tester,
      size: tall,
      database: await memoryDatabase(
        tasks: [testTask('a', title: 'Call the library', minutes: 10)],
      ),
    );
    expect(
      tester.getSemantics(
        find.bySemanticsLabel(
          'Open Call the library. On your list for any day. 10 min',
        ),
      ),
      isSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });

  for (final size in [const Size(320, 568), const Size(820, 1180)]) {
    testWidgets('suggestions fit at ${size.width} wide with large text', (
      tester,
    ) async {
      await pumpApp(
        tester,
        size: size,
        textScale: 2,
        database: await memoryDatabase(
          goals: testGoals,
          tasks: [testTask('a', title: 'Call the library', minutes: 95)],
        ),
      );
      await go(tester, Destination.home.path);
      expect(find.text('Suggested for today'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

class _StuckSkips implements SkipRepository {
  @override
  Future<Set<String>> skippedOn(DateTime day) async => {};

  @override
  Future<void> skip(DateTime day, String key) async =>
      throw StateError('disk full');

  @override
  Future<void> unskip(DateTime day, String key) => skip(day, key);
}
