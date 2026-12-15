import 'dart:async';
import 'dart:convert';

import 'package:ashuos/core/router/app_router.dart';
import 'package:ashuos/core/router/destinations.dart';
import 'package:ashuos/core/utils/check_text.dart';
import 'package:ashuos/features/efforts/data/local_effort_repository.dart';
import 'package:ashuos/features/efforts/domain/effort.dart';
import 'package:ashuos/features/goals/data/local_goal_repository.dart';
import 'package:ashuos/features/goals/domain/goal.dart';
import 'package:ashuos/features/habits/data/local_habit_repository.dart';
import 'package:ashuos/features/planner/data/api_planner.dart';
import 'package:ashuos/features/planner/data/local_plan_repository.dart';
import 'package:ashuos/features/planner/domain/goal_plan.dart';
import 'package:ashuos/features/planner/presentation/planner_settings_screen.dart';
import 'package:ashuos/features/tasks/data/local_task_repository.dart';
import 'package:ashuos/features/tasks/domain/task.dart';
import 'package:ashuos/shared/models/life_area.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast.dart' show Database;

import '../fixtures.dart';
import '../helpers.dart';

const testKey = 'sk-ant-test-0000000000000000';

Map<String, Object?> habit({
  Object? days = const ['Thu', 'Mon', 'Mon'],
  Object? minutes = 60,
  Object? steps = const ['Learn one topic', 'Do ten questions'],
  Object? small = 'Do three questions',
}) => {
  'title': 'Study one topic',
  'days': days,
  'minutes': minutes,
  'steps': steps,
  'small_version': small,
};

Map<String, Object?> answer({
  Object? milestones,
  Object? system,
  Object? tasks,
}) => {
  'milestones':
      milestones ??
      [
        {'title': 'Cloud basics', 'done_when': 'I can explain the cloud'},
        {'title': 'Main services', 'done_when': 'I can name ten services'},
      ],
  'system':
      system ??
      {
        'title': 'Evening study',
        'purpose': 'Moves the exam closer every week.',
        'habits': [habit()],
      },
  'tasks':
      tasks ??
      [
        {'title': 'Read the exam guide', 'minutes': 30, 'days_from_now': 0},
        {'title': 'Watch lesson one', 'minutes': 45, 'days_from_now': 2},
      ],
};

final testPlan = readPlan(answer())!;

/// What the service sends back around an answer.
String message(Object? answer, {String stop = 'end_turn'}) => jsonEncode({
  'stop_reason': stop,
  'content': [
    {'type': 'thinking', 'thinking': ''},
    {'type': 'text', 'text': answer is String ? answer : jsonEncode(answer)},
  ],
});

/// Remembers what would have been sent.
class Wire {
  Wire(this.status, this.body);

  int status;
  String body;
  Uri? address;
  Map<String, String> headers = {};
  Map<String, Object?> sent = {};

  Future<(int, String)> post(
    Uri address, {
    required Map<String, String> headers,
    required Object body,
    required Duration timeout,
  }) async {
    this.address = address;
    this.headers = headers;
    sent = (jsonDecode(jsonEncode(body)) as Map).cast();
    return (status, this.body);
  }
}

Future<PlannerProblem> problemOf(Future<GoalPlan> plan) async {
  try {
    await plan;
  } on PlannerException catch (error) {
    return error.problem;
  }
  fail('A plan came back.');
}

void main() {
  setUpAll(loadInter);

  group('reading an answer', () {
    test('a good one becomes a plan', () {
      expect(
        [for (final m in testPlan.milestones) m.title],
        ['Cloud basics', 'Main services'],
      );
      final planned = testPlan.system!.habits.single;
      expect(planned.days, [1, 4], reason: 'in order, and each one once');
      expect(planned.steps, ['Learn one topic', 'Do ten questions']);
      expect(planned.smallVersion, 'Do three questions');
      expect(testPlan.tasks.last.inDays, 2);
    });

    test('anything odd is turned down, not repaired', () {
      Object task(Object? title, Object? minutes, Object? days) => [
        {'title': title, 'minutes': minutes, 'days_from_now': days},
      ];
      for (final bad in <Object?>[
        null,
        'text',
        <Object>[],
        {'milestones': <Object>[]},
        answer(milestones: <Object>[]),
        answer(
          milestones: [
            for (var i = 0; i < 9; i++) {'title': 'x'},
          ],
        ),
        answer(
          milestones: [
            {'title': '  ', 'done_when': 'x'},
          ],
        ),
        answer(system: 'none'),
        for (final bad in [
          <Object>[],
          [for (var i = 0; i < 5; i++) habit()],
          [habit(days: <Object>[])],
          [
            habit(days: ['Monday']),
          ],
          [habit(days: 'Mon')],
          [habit(minutes: 0)],
          [habit(steps: <Object>[])],
          [
            habit(steps: [1]),
          ],
          [habit(small: null)],
          ['Study'],
        ])
          answer(system: {'title': 'S', 'purpose': 'P', 'habits': bad}),
        answer(tasks: <Object>[]),
        answer(tasks: task('Read', '30', 0)),
        answer(tasks: task('Read', 30, -1)),
        answer(tasks: task('Read', 9000, 0)),
        answer(tasks: task(null, 30, 0)),
      ]) {
        expect(readPlan(bad), isNull, reason: '$bad');
      }
    });
  });

  test('a long text is shortened, never a reason to lose the plan', () {
    // A real answer had a first task like this one.
    const long =
        'Find the official exam guide on the AWS site, read the four domains, '
        'and copy the Cloud Concepts topics into a study note for later use';
    expect(long.length, greaterThan(120));
    final plan = readPlan(
      answer(
        tasks: [
          {'title': long, 'minutes': 30, 'days_from_now': 0},
        ],
        milestones: [
          {'title': 'x' * 300, 'done_when': 'y ' * 900},
        ],
      ),
    )!;
    final title = plan.tasks.single.title;
    expect(title, startsWith('Find the official exam guide'));
    expect(title, endsWith('…'));
    expect(title, isNot(contains(' …')));
    expect(titleProblem(title), isNull);
    expect(titleProblem(plan.milestones.single.title), isNull);
    expect(noteProblem(plan.milestones.single.doneWhen), isNull);
  });

  test('a used plan links everything to the goal', () {
    var count = 0;
    final added = whatToAdd(
      testPlan,
      testGoals[2],
      now: testNow,
      newId: () => 'id${count++}',
    );
    expect(added.system!.kind, EffortKind.system);
    expect(added.system!.goalId, 'trek');
    expect(added.system!.area, LifeArea.exploration);
    expect(
      [for (final task in added.tasks) task.day],
      [testToday, DateTime(2026, 12, 5)],
    );
    for (final task in added.tasks) {
      expect(task.goalId, 'trek');
      expect(task.milestoneId, added.milestones.first.id);
      expect(task.effortId, isNull, reason: 'a system is not a task list');
    }
    final routine = added.habits.single;
    expect(routine.effortId, added.system!.id);
    expect(routine.days, {1, 4});
    expect(routine.area, LifeArea.exploration);
    final ids = [
      added.system!.id,
      for (final m in added.milestones) m.id,
      for (final t in added.tasks) t.id,
    ];
    expect(ids.toSet(), hasLength(ids.length));
    expect(
      added.tasks[0].createdAt.isBefore(added.tasks[1].createdAt),
      isTrue,
      reason: 'the suggested order stays',
    );
  });

  test('a routine for a system adds its habits there, and nothing else', () {
    final added = whatToAdd(
      testPlan,
      testGoals[0],
      now: testNow,
      newId: () => 'x',
      into: 'mine',
    );
    expect(added.milestones, isEmpty);
    expect(added.tasks, isEmpty);
    expect(added.system, isNull);
    expect(added.habits.single.effortId, 'mine');
  });

  test('a goal with milestones gets tasks for its own next one', () {
    final added = whatToAdd(
      testPlan,
      testGoals[0],
      now: testNow,
      newId: () => 'x',
    );
    expect(added.tasks.first.milestoneId, 'next');
  });

  group('asking', () {
    final secret = Goal(
      id: 'id-stays-here',
      title: 'Pass the exam',
      why: 'A better job',
      area: LifeArea.career,
      createdAt: testNow,
      targetDate: DateTime(2027, 3, 14),
      milestones: const [Milestone(id: 'm', title: 'Private milestone')],
    );

    test(
      'sends the title, the reason and the area, and nothing else',
      () async {
        final wire = Wire(200, message(answer()));
        final plan = await ApiPlanner(
          FakeVault(key: testKey),
          post: wire.post,
        ).planFor(secret);
        expect(plan.milestones, hasLength(2));

        expect(
          wire.address,
          Uri.parse('https://api.anthropic.com/v1/messages'),
        );
        expect(wire.headers['x-api-key'], testKey);
        expect(wire.headers['anthropic-version'], '2026-10-21');
        expect(wire.sent['messages'], [
          {
            'role': 'user',
            'content':
                'Goal: Pass the exam\n'
                'Why it matters: A better job\n'
                'Area of life: Career and craft',
          },
        ]);
        final everything = jsonEncode(wire.sent);
        for (final private in ['id-stays-here', '2027', 'Private', testKey]) {
          expect(everything, isNot(contains(private)));
        }
      },
    );

    test('an empty reason is left out', () async {
      final wire = Wire(200, message(answer()));
      await ApiPlanner(
        FakeVault(key: testKey),
        post: wire.post,
      ).planFor(testGoals[2]);
      expect(jsonEncode(wire.sent['messages']), isNot(contains('Why')));
    });

    test('without a key nothing is sent', () async {
      final wire = Wire(200, message(answer()));
      final plan = ApiPlanner(FakeVault(), post: wire.post).planFor(secret);
      expect(await problemOf(plan), PlannerProblem.noKey);
      expect(wire.address, isNull);
    });

    for (final (status, body, problem) in [
      (401, '{}', PlannerProblem.badKey),
      (403, '{}', PlannerProblem.badKey),
      (402, '{}', PlannerProblem.noCredit),
      (429, '{}', PlannerProblem.busy),
      (529, '{}', PlannerProblem.busy),
      (500, '{}', PlannerProblem.busy),
      (400, '{}', PlannerProblem.unexpected),
      (200, message('', stop: 'refusal'), PlannerProblem.refused),
      (200, message(answer(), stop: 'max_tokens'), PlannerProblem.unreadable),
      (200, message('{"milest'), PlannerProblem.unreadable),
      (200, message(answer(tasks: 1)), PlannerProblem.unreadable),
      (200, '<html>', PlannerProblem.unreadable),
      (200, '[]', PlannerProblem.unreadable),
    ]) {
      test('$status ${body.length} bytes means ${problem.name}', () async {
        final plan = ApiPlanner(
          FakeVault(key: testKey),
          post: Wire(status, body).post,
        ).planFor(secret);
        expect(await problemOf(plan), problem);
      });
    }

    test('an error says what happened, without the key or the goal', () async {
      try {
        await ApiPlanner(
          FakeVault(key: testKey),
          post: Wire(400, '{"error": "$testKey Pass the exam"}').post,
        ).planFor(secret);
        fail('A plan came back.');
      } on PlannerException catch (error) {
        expect('$error', 'PlannerException: unexpected 400');
      }
    });
  });

  group('saving a plan', () {
    late Database database;

    setUp(() async => database = await memoryDatabase(goals: testGoals));
    tearDown(() => database.close());

    test('adds to what the goal already has', () async {
      final added = whatToAdd(
        testPlan,
        testGoals[0],
        now: testNow,
        newId: () => 'n${DateTime.now().microsecondsSinceEpoch}',
      );
      await LocalPlanRepository(database).add(
        'read',
        milestones: [added.milestones.first],
        system: added.system,
        habits: added.habits,
        tasks: [added.tasks.first],
      );
      final goal = (await LocalGoalRepository(database).all()).first;
      expect(goal.milestones, hasLength(5));
      expect(goal.doneCount, 2, reason: 'progress is kept');
      expect(await LocalEffortRepository(database).all(), hasLength(1));
      expect(await LocalHabitRepository(database).all(), hasLength(1));
    });

    test('for a goal that is gone saves nothing at all', () async {
      final added = whatToAdd(
        testPlan,
        testGoals[0],
        now: testNow,
        newId: () => 'x',
      );
      await expectLater(
        LocalPlanRepository(database).add(
          'gone',
          milestones: added.milestones,
          system: added.system,
          habits: added.habits,
          tasks: added.tasks,
        ),
        throwsStateError,
      );
      expect(await LocalEffortRepository(database).all(), isEmpty);
      expect(await LocalHabitRepository(database).all(), isEmpty);
      expect(await LocalTaskRepository(database).all(), isEmpty);
    });
  });

  test('a key is checked before it is saved', () {
    expect(keyProblem(testKey), isNull);
    expect(keyProblem('  $testKey  '), isNull);
    expect(keyProblem(''), 'Paste your key here.');
    for (final bad in ['hello', 'sk-ant-', 'sk-ant-00000 0000000000000']) {
      expect(keyProblem(bad), contains('starts with sk-ant-'), reason: bad);
    }
  });

  Future<void> addGoal(WidgetTester tester) async {
    await go(tester, Destination.goals.path);
    await tap(tester, find.text('Add goal'));
    await tester.enterText(field('Goal'), 'AWS CCP certification');
    await choose(tester, 'Area of life', 'Career and craft');
    await tap(tester, find.text('Add goal').last);
  }

  testWidgets('a new goal gets its plan by itself, and one tap saves it', (
    tester,
  ) async {
    final planner = FakePlanner((_) async => testPlan);
    final database = await pumpApp(
      tester,
      size: tall,
      vault: FakeVault(key: testKey),
      planner: planner,
      database: await memoryDatabase(),
    );
    await addGoal(tester);
    expect(planner.asked.single.title, 'AWS CCP certification');
    expect(find.text('Read the exam guide'), findsOneWidget);
    expect(find.text('Today, 30 min'), findsOneWidget);
    expect(find.text('Dec 5, 2026, 45 min'), findsOneWidget);
    expect(
      await LocalTaskRepository(database).all(),
      isEmpty,
      reason: 'a suggestion changes nothing by itself',
    );

    await tap(tester, find.text('Use this plan'));
    expect(find.text('0 of 2 milestones'), findsOneWidget);
    await tap(tester, find.text('Evening study'));
    expect(find.text('Mon, Thu. 1 h'), findsOneWidget);
    expect(find.text('0 of 2 this week'), findsWidgets);
    expect(find.text('1. Learn one topic'), findsOneWidget);
    expect(find.text('Tasks'), findsNothing);
    await go(tester, Destination.home.path);
    expect(find.text('Study one topic'), findsOneWidget);
    expect(find.text('Start with “Read the exam guide”'), findsOneWidget);
    expect(planner.asked, hasLength(1));

    final tasks = await LocalTaskRepository(database).all();
    expect(tasks, hasLength(2));
    expect(tasks.every((Task task) => task.effortId == null), isTrue);
  });

  testWidgets('only what is kept is saved', (tester) async {
    final database = await pumpApp(
      tester,
      size: tall,
      vault: FakeVault(key: testKey),
      planner: FakePlanner((_) async => testPlan),
      database: await memoryDatabase(),
    );
    await addGoal(tester);
    for (final title in [
      'Watch lesson one',
      'Study one topic',
      'Main services',
    ]) {
      await tap(tester, find.text(title));
    }
    await tap(tester, find.text('Use this plan'));
    final goal = (await LocalGoalRepository(database).all()).single;
    expect(goal.milestones.single.title, 'Cloud basics');
    expect(await LocalEffortRepository(database).all(), isEmpty);
    final task = (await LocalTaskRepository(database).all()).single;
    expect(task.title, 'Read the exam guide');
    expect(task.effortId, isNull);
    expect(task.milestoneId, goal.milestones.single.id);
  });

  testWidgets('a system without a routine can have one suggested', (
    tester,
  ) async {
    final planner = FakePlanner((_) async => testPlan);
    final database = await pumpApp(
      tester,
      size: tall,
      vault: FakeVault(key: testKey),
      planner: planner,
    );
    await go(tester, AppRoutes.effort('practice'));
    expect(find.text('No routine yet'), findsWidgets);
    await tap(tester, find.text('Suggest a routine'));
    expect(planner.asked.single.id, 'swim');
    expect(find.text('First tasks'), findsNothing);
    expect(find.text('Milestones'), findsNothing);

    await tap(tester, find.text('Use this routine'));
    // Back on the system, which now runs.
    expect(find.text('Swimming practice'), findsOneWidget);
    expect(find.text('Study one topic'), findsOneWidget);
    expect(find.text('On a hard day'), findsOneWidget);
    expect(
      (await LocalHabitRepository(database).all()).single.effortId,
      'practice',
    );
    expect(
      (await LocalEffortRepository(database).all()).length,
      testEfforts.length,
      reason: 'no second system',
    );
    expect(
      (await LocalGoalRepository(database).all())[1].milestones,
      hasLength(2),
    );
  });

  testWidgets('no thanks saves nothing, and the goal stays', (tester) async {
    final database = await pumpApp(
      tester,
      size: tall,
      vault: FakeVault(key: testKey),
      planner: FakePlanner((_) async => testPlan),
      database: await memoryDatabase(),
    );
    await addGoal(tester);
    await tap(tester, find.text('No thanks'));
    expect(
      find.text('No milestones yet. They show you are getting closer.'),
      findsOneWidget,
    );
    expect(
      (await LocalGoalRepository(database).all()).single.milestones,
      isEmpty,
    );
  });

  testWidgets('leaving and coming back never asks twice', (tester) async {
    final planner = FakePlanner((_) async => testPlan);
    await pumpApp(
      tester,
      size: tall,
      vault: FakeVault(key: testKey),
      planner: planner,
    );
    await go(tester, AppRoutes.goalPlan('trek'));
    // Another section keeps the page. Going back to the goal closes it.
    for (final path in [Destination.home.path, AppRoutes.goal('trek')]) {
      await go(tester, path);
      await go(tester, AppRoutes.goalPlan('trek'));
    }
    expect(find.text('Use this plan'), findsOneWidget);
    expect(planner.asked, hasLength(1));
    await tap(tester, find.text('Make another'));
    expect(planner.asked, hasLength(2));
  });

  testWidgets('it says it is working, and what went wrong', (tester) async {
    final waiting = Completer<GoalPlan>();
    final planner = FakePlanner((_) => waiting.future);
    await pumpApp(
      tester,
      size: tall,
      vault: FakeVault(key: testKey),
      planner: planner,
    );
    // The spinner never settles.
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
        .read(routerProvider)
        .go(AppRoutes.goalPlan('trek'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Making your plan.'), findsOneWidget);

    waiting.completeError(const PlannerException(PlannerProblem.offline));
    await tester.pumpAndSettle();
    expect(find.text('No internet'), findsOneWidget);
    planner.answer = (_) async => testPlan;
    await tap(tester, find.text('Try again'));
    expect(find.text('Use this plan'), findsOneWidget);
  });

  testWidgets('a problem nobody expected shows its code', (tester) async {
    await pumpApp(
      tester,
      size: tall,
      vault: FakeVault(key: testKey),
      planner: FakePlanner(
        (_) async => throw const PlannerException(
          PlannerProblem.unexpected,
          status: 400,
        ),
      ),
    );
    await go(tester, AppRoutes.goalPlan('trek'));
    expect(find.textContaining('Code: unexpected 400.'), findsOneWidget);
  });

  testWidgets('a key that is not accepted leads to the key', (tester) async {
    await pumpApp(
      tester,
      size: tall,
      vault: FakeVault(key: testKey),
      planner: FakePlanner(
        (_) async => throw const PlannerException(PlannerProblem.badKey),
      ),
    );
    await go(tester, AppRoutes.goalPlan('trek'));
    expect(find.text('Your key was not accepted'), findsOneWidget);
    await tap(tester, find.text('Check the key'));
    expect(find.text('Your key is saved'), findsOneWidget);
  });

  testWidgets('without a key, a new goal opens and offers to set it up', (
    tester,
  ) async {
    final vault = FakeVault();
    final planner = FakePlanner((_) async => testPlan);
    await pumpApp(
      tester,
      size: tall,
      vault: vault,
      planner: planner,
      database: await memoryDatabase(),
    );
    await addGoal(tester);
    expect(find.text('Let AshuOS plan this'), findsOneWidget);
    expect(planner.asked, isEmpty);

    await tap(tester, find.text('Set it up'));
    await tap(tester, find.text('Save key'));
    expect(find.text('Paste your key here.'), findsOneWidget);
    await tester.enterText(field('Your key'), '  $testKey ');
    await tap(tester, find.text('Save key'));
    expect(vault.key, testKey);
    expect(find.text('Your key is saved'), findsOneWidget);
    expect(find.textContaining(testKey), findsNothing);

    await tap(tester, find.text('Remove key'));
    await tap(tester, find.text('Remove'));
    expect(vault.key, isNull);
  });

  testWidgets('the key is hidden while it is typed', (tester) async {
    await pumpApp(tester, size: tall);
    await go(tester, AppRoutes.planner);
    final input = tester.widget<TextField>(field('Your key'));
    expect(input.obscureText, isTrue);
    expect(input.enableSuggestions, isFalse);
    expect(input.autocorrect, isFalse);
  });

  testWidgets('a device without a safe place never offers it', (tester) async {
    final planner = FakePlanner((_) async => testPlan);
    await pumpApp(
      tester,
      size: tall,
      vault: FakeVault(key: testKey, isSupported: false),
      planner: planner,
      database: await memoryDatabase(),
    );
    await addGoal(tester);
    expect(find.text('Let AshuOS plan this'), findsNothing);
    expect(planner.asked, isEmpty);
    await go(tester, AppRoutes.planner);
    expect(find.text('Not on this device'), findsOneWidget);
  });

  for (final size in [const Size(320, 568), const Size(1440, 900)]) {
    testWidgets('the plan fits at ${size.width} wide with large text', (
      tester,
    ) async {
      await pumpApp(
        tester,
        size: size,
        textScale: 2,
        vault: FakeVault(key: testKey),
        planner: FakePlanner((_) async => testPlan),
      );
      await go(tester, AppRoutes.goalPlan('read'));
      expect(find.text('Use this plan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
