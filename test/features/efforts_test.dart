import 'dart:io';

import 'package:ashuos/core/router/app_router.dart';
import 'package:ashuos/core/router/destinations.dart';
import 'package:ashuos/core/storage/open_database_io.dart';
import 'package:ashuos/features/efforts/data/effort_record.dart';
import 'package:ashuos/features/efforts/data/local_effort_repository.dart';
import 'package:ashuos/features/efforts/domain/effort.dart';
import 'package:ashuos/features/efforts/presentation/effort_providers.dart';
import 'package:ashuos/features/goals/data/local_goal_repository.dart';
import 'package:ashuos/features/goals/domain/goal.dart';
import 'package:ashuos/features/goals/presentation/goal_form.dart';
import 'package:ashuos/features/goals/presentation/goal_providers.dart';
import 'package:ashuos/features/history/data/history_store.dart';
import 'package:ashuos/features/tasks/data/local_task_repository.dart';
import 'package:ashuos/features/tasks/data/task_record.dart';
import 'package:ashuos/features/tasks/domain/task.dart';
import 'package:ashuos/shared/models/life_area.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast.dart' show Database;

import '../fixtures.dart';
import '../helpers.dart';

Future<Effort> savedEffort(Database database, String id) async =>
    (await LocalEffortRepository(
      database,
    ).all()).singleWhere((effort) => effort.id == id);

Future<Task> savedTask(Database database, String id) async =>
    (await LocalTaskRepository(
      database,
    ).all()).singleWhere((task) => task.id == id);

Future<Set<String>> places(Database database) async => {
  for (final entry in await LocalHistoryRepository(database).all()) entry.key,
};

/// The usual goals, with tasks inside the projects and systems.
Future<Database> linked() => memoryDatabase(
  goals: testGoals,
  efforts: testEfforts,
  tasks: [
    testTask(
      'post',
      title: 'Write the first post',
      goalId: 'read',
      milestoneId: 'next',
      effortId: 'blog',
      area: LifeArea.intellect,
    ),
    testTask(
      'name',
      title: 'Pick a name',
      goalId: 'read',
      effortId: 'blog',
      completedAt: DateTime(2026, 12, 2, 9),
    ),
    testTask(
      'laps',
      title: 'Swim ten laps',
      goalId: 'swim',
      effortId: 'practice',
    ),
    testTask('alone', title: 'Call the library'),
  ],
);

class BrokenGoals implements GoalRepository {
  @override
  Future<List<Goal>> all() async => throw StateError('unreadable');

  @override
  Future<void> save(Goal goal) => throw UnimplementedError();

  @override
  Future<void> delete(String id) => throw UnimplementedError();
}

/// Cannot be read until told otherwise.
class StuckEfforts implements EffortRepository {
  bool stuck = true;

  @override
  Future<List<Effort>> all() async =>
      stuck ? throw StateError('unreadable') : testEfforts;

  @override
  Future<void> save(Effort effort) => throw UnimplementedError();

  @override
  Future<void> delete(String id) => throw UnimplementedError();
}

void main() {
  setUpAll(loadInter);

  group('the rules', () {
    final done = testTask('a', completedAt: testNow);
    final open = testTask('b');

    test('a project counts towards its end, a system does not', () {
      const project = EffortKind.project;
      const system = EffortKind.system;
      expect(tasksNote(project, []), 'No tasks yet');
      expect(tasksNote(project, [open]), '0 of 1 task done');
      expect(tasksNote(project, [done, open]), '1 of 2 tasks done');
      expect(tasksNote(system, []), 'No tasks yet');
      expect(tasksNote(system, [done, open]), '1 task to do');
      expect(tasksNote(system, [open, open]), '2 tasks to do');
      expect(tasksNote(system, [done]), 'Nothing to do right now');
    });

    test('ending and reopening keeps everything else', () {
      for (final effort in testEfforts) {
        expect(
          effortToRecord(effort.ended(testNow).ended(null)),
          effortToRecord(effort)..['endedAt'] = null,
        );
      }
    });

    test('what stays behind is said in plain words', () {
      String? stays(int tasks, int projects, int systems) =>
          whatStays(tasks: tasks, projects: projects, systems: systems);
      expect(stays(0, 0, 0), isNull);
      expect(stays(1, 0, 0), 'Its 1 task stays, without a goal.');
      expect(stays(0, 0, 2), 'Its 2 systems stay, without a goal.');
      expect(
        stays(3, 1, 1),
        'Its 3 tasks, 1 project and 1 system stay, without a goal.',
      );
    });

    test('names of kinds never change, because they are saved', () {
      expect(
        [for (final kind in EffortKind.values) kind.name],
        ['project', 'system'],
      );
    });
  });

  group('saving', () {
    late Database database;
    late LocalEffortRepository efforts;
    late LocalGoalRepository goals;

    setUp(() async {
      database = await linked();
      efforts = LocalEffortRepository(database);
      goals = LocalGoalRepository(database);
    });
    tearDown(() => database.close());

    Effort moved(Effort effort, String? goalId) => Effort(
      id: effort.id,
      kind: effort.kind,
      title: effort.title,
      area: effort.area,
      goalId: goalId,
      createdAt: effort.createdAt,
    );

    test('keeps everything', () {
      for (final effort in testEfforts) {
        final record = effortToRecord(effort);
        expect(effortToRecord(effortFromRecord(effort.id, record)), record);
      }
    });

    test(
      'a finished project is in the history, a stopped system is not',
      () async {
        expect(await places(database), contains('project-shelf'));
        await efforts.save(testEfforts[0].ended(testNow));
        await efforts.save(testEfforts[1].ended(testNow));
        final found = await places(database);
        expect(found, contains('project-blog'));
        expect(found.where((place) => place.contains('practice')), isEmpty);

        await efforts.save(testEfforts[0]);
        expect(await places(database), isNot(contains('project-blog')));
      },
    );

    test('moving to another goal takes its tasks along', () async {
      await efforts.save(moved(testEfforts[0], 'trek'));
      final post = await savedTask(database, 'post');
      expect(post.goalId, 'trek');
      expect(post.milestoneId, isNull, reason: 'it was the old goal’s');
      expect((await savedTask(database, 'laps')).goalId, 'swim');
      final entry = (await LocalHistoryRepository(
        database,
      ).all()).singleWhere((e) => e.key == 'task-name');
      expect(entry.goalId, 'trek', reason: 'the history follows');
    });

    test('saving it in the same goal leaves its tasks alone', () async {
      await efforts.save(testEfforts[0]);
      expect((await savedTask(database, 'post')).milestoneId, 'next');
    });

    test('deleting it keeps its tasks, with their goal', () async {
      await efforts.delete('blog');
      final post = await savedTask(database, 'post');
      expect(post.effortId, isNull);
      expect(post.goalId, 'read');
      expect(post.milestoneId, 'next');
      expect((await savedTask(database, 'laps')).effortId, 'practice');
    });

    test('deleting a finished project keeps it in the history', () async {
      await efforts.delete('shelf');
      expect(await places(database), contains('project-shelf'));
    });

    test(
      'deleting a goal keeps its projects and their tasks together',
      () async {
        await efforts.save(testEfforts[0].ended(testNow));
        await goals.delete('read');
        final blog = await savedEffort(database, 'blog');
        expect(blog.goalId, isNull);
        expect(blog.endedAt, testNow);
        expect(blog.note, 'Five posts online');
        final post = await savedTask(database, 'post');
        expect(post.goalId, isNull);
        expect(post.effortId, 'blog');
        expect((await savedEffort(database, 'practice')).goalId, 'swim');
        final entry = (await LocalHistoryRepository(
          database,
        ).all()).singleWhere((e) => e.key == 'project-blog');
        expect(entry.goalId, isNull);
      },
    );

    test('a task saved before projects existed still opens', () {
      final old = taskToRecord(testTasks.first)..remove('effortId');
      expect(taskFromRecord('draft', old).effortId, isNull);
    });

    test('on disk, they are still there after a restart', () async {
      final folder = await Directory.systemTemp.createTemp('ashuos_test');
      addTearDown(() => folder.delete(recursive: true));
      final file = File('${folder.path}/ashuos.db');
      final first = await openDatabaseFile(file);
      for (final effort in testEfforts) {
        await LocalEffortRepository(first).save(effort);
      }
      await first.close();
      final second = await openDatabaseFile(file);
      expect(
        [
          for (final effort in await LocalEffortRepository(second).all())
            effortToRecord(effort),
        ],
        [for (final effort in testEfforts) effortToRecord(effort)],
      );
      await second.close();
    });
  });

  testWidgets('a project with a task survives a restart', (tester) async {
    final database = await pumpApp(tester, size: tall);
    await go(tester, Destination.goals.path);
    await tap(tester, find.byKey(const ValueKey('show-Projects')));
    expect(find.text('Start a reading blog'), findsOneWidget);
    expect(find.text('Swimming practice'), findsNothing);
    expect(find.text('Finished Nov 30, 2026'), findsOneWidget);

    await tap(tester, find.text('Add project'));
    await tester.enterText(field('Project'), 'Plan the trek');
    await tester.enterText(field('What done looks like'), 'Route on paper');
    await choose(tester, 'Goal', 'Walk a three-day trek');
    await tap(tester, find.text('Add project').last);

    // The new project opens by itself.
    expect(find.text('Route on paper'), findsOneWidget);
    await tap(tester, find.text('Add task'));
    await tester.enterText(field('What needs doing'), 'Buy a map');
    expect(find.text('Goal: Walk a three-day trek'), findsOneWidget);
    await tap(tester, find.text('Add task').last);
    expect(find.text('0 of 1 task done'), findsOneWidget);

    await restart(tester, database);
    final effort = (await LocalEffortRepository(database).all()).last;
    expect(effort.kind, EffortKind.project);
    expect(effort.goalId, 'trek');
    expect(effort.area, LifeArea.exploration, reason: 'taken from its goal');
    final task = (await LocalTaskRepository(
      database,
    ).all()).singleWhere((t) => t.title == 'Buy a map');
    expect(task.effortId, effort.id);
    expect(task.goalId, 'trek');
    await go(tester, AppRoutes.effort(effort.id));
    expect(find.text('Buy a map'), findsOneWidget);
  });

  testWidgets('a system can be added from a goal, and stopped', (tester) async {
    final database = await pumpApp(tester, size: tall);
    await go(tester, AppRoutes.goal('trek'));
    await tap(tester, find.text('Add system'));
    expect(find.text('Target date'), findsNothing, reason: 'it has no end');
    await tester.enterText(field('System'), 'Weekend walks');
    await tap(tester, find.text('Add system').last);

    await tap(tester, find.text('Stop this system'));
    expect(find.textContaining('Stopped Dec 3, 2026'), findsOneWidget);
    await go(tester, AppRoutes.history);
    expect(find.text('Weekend walks'), findsNothing);
    final walks = (await LocalEffortRepository(database).all()).last;
    expect(walks.goalId, 'trek');
    expect(walks.isOpen, isFalse);

    await go(tester, AppRoutes.effort(walks.id));
    await tap(tester, find.text('Start it again'));
    expect((await savedEffort(database, walks.id)).isOpen, isTrue);
  });

  testWidgets('a finished project shows in the history, and can be taken out', (
    tester,
  ) async {
    final database = await pumpApp(tester, size: tall);
    await go(tester, AppRoutes.effort('blog'));
    await tap(tester, find.text('Mark project as finished'));
    await go(tester, AppRoutes.history);
    expect(find.text('Start a reading blog'), findsOneWidget);
    await tap(tester, find.byTooltip('Take out Start a reading blog'));
    await tap(tester, find.text('Take out'));
    expect(find.text('Start a reading blog'), findsNothing);
    expect((await savedEffort(database, 'blog')).isOpen, isTrue);
  });

  testWidgets('a goal shows its own projects and systems', (tester) async {
    await pumpApp(tester, size: tall, database: await linked());
    await go(tester, AppRoutes.goal('read'));
    expect(find.text('1 of 2 tasks done. By Dec 20, 2026'), findsOneWidget);
    expect(find.text('Swimming practice'), findsNothing);
    await tap(tester, find.text('1 of 2 tasks done. By Dec 20, 2026'));
    expect(find.text('Five posts online'), findsOneWidget);
    expect(find.text('Pick a name'), findsOneWidget);
    expect(find.text('Swim ten laps'), findsNothing);
    // And back to its goal.
    await tap(tester, find.text('Read 12 geopolitics books'));
    expect(find.text('2 of 4 milestones'), findsOneWidget);
  });

  testWidgets('putting a task in a project gives it the project’s goal', (
    tester,
  ) async {
    final database = await pumpApp(
      tester,
      size: tall,
      database: await linked(),
    );
    await tap(tester, find.text('Call the library'));
    await choose(tester, 'Project or system', 'Swimming practice');
    expect(find.text('Goal: Swim 2 km without stopping'), findsOneWidget);
    await tap(tester, find.text('Save'));
    var task = await savedTask(database, 'alone');
    expect(task.effortId, 'practice');
    expect(task.goalId, 'swim');
    expect(task.area, LifeArea.physical);

    // Taking it out again leaves the goal, and the goal can be changed.
    await tap(tester, find.text('Call the library'));
    await choose(tester, 'Project or system', 'None');
    await choose(tester, 'Goal', 'No goal');
    await tap(tester, find.text('Save'));
    task = await savedTask(database, 'alone');
    expect(task.effortId, isNull);
    expect(task.goalId, isNull);
  });

  testWidgets('an ended project is not offered to tasks', (tester) async {
    await pumpApp(tester, size: tall);
    await tap(tester, find.text('Add task').first);
    await tap(tester, dropdown('Project or system'));
    expect(find.text('Start a reading blog'), findsOneWidget);
    expect(find.text('Build a bookshelf'), findsNothing);
  });

  testWidgets('deleting a project goes back, and its tasks stay', (
    tester,
  ) async {
    final database = await pumpApp(
      tester,
      size: tall,
      database: await linked(),
    );
    await go(tester, AppRoutes.effort('blog'));
    await tap(tester, find.text('Edit project'));
    await tap(tester, find.text('Delete project'));
    await tap(tester, find.text('Delete'));
    expect(find.text('Start a reading blog'), findsNothing);
    expect((await savedTask(database, 'post')).effortId, isNull);
    await go(tester, AppRoutes.effort('blog'));
    expect(find.text('This is not here'), findsOneWidget);
  });

  testWidgets('a project needs a name and an area', (tester) async {
    final database = await pumpApp(tester, size: tall);
    await go(tester, Destination.goals.path);
    await tap(tester, find.byKey(const ValueKey('show-Systems')));
    await tap(tester, find.text('Add system'));
    await tap(tester, find.text('Add system').last);
    expect(find.text('Give it a name.'), findsOneWidget);
    expect(find.text('Choose an area of life.'), findsOneWidget);
    expect(
      await LocalEffortRepository(database).all(),
      hasLength(testEfforts.length),
    );
  });

  testWidgets('no projects and no systems say what they are', (tester) async {
    await pumpApp(tester, size: tall, database: await memoryDatabase());
    await go(tester, Destination.goals.path);
    await tap(tester, find.byKey(const ValueKey('show-Projects')));
    expect(find.text('No projects yet'), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('show-Systems')));
    expect(find.text('No systems yet'), findsOneWidget);
  });

  testWidgets('editing a task while goals cannot be read keeps its links', (
    tester,
  ) async {
    final database = await pumpApp(
      tester,
      size: tall,
      database: await linked(),
      overrides: [goalRepositoryProvider.overrideWith((ref) => BrokenGoals())],
    );
    await go(tester, AppRoutes.tasks);
    await tap(tester, find.text('Write the first post'));
    await tester.enterText(field('What needs doing'), 'Write post one');
    await tap(tester, find.text('Save'));
    final post = await savedTask(database, 'post');
    expect(post.title, 'Write post one');
    expect(post.goalId, 'read');
    expect(post.milestoneId, 'next');
    expect(post.effortId, 'blog');
  });

  testWidgets('projects that cannot be read say so, and recover', (
    tester,
  ) async {
    final efforts = StuckEfforts();
    await pumpApp(
      tester,
      size: tall,
      overrides: [effortRepositoryProvider.overrideWith((ref) => efforts)],
    );
    await go(tester, Destination.goals.path);
    await tap(tester, find.byKey(const ValueKey('show-Projects')));
    expect(find.text('Could not load your projects'), findsOneWidget);
    efforts.stuck = false;
    await tap(tester, find.text('Try again'));
    expect(find.text('Start a reading blog'), findsOneWidget);
  });

  for (final (path, content) in [
    (Destination.home.path, 'Swim 1,000 m'),
    (AppRoutes.tasks, 'Swim 1,000 m'),
    (Destination.goals.path, 'Swim 2 km without stopping'),
    (AppRoutes.goal('read'), '2 of 4 milestones'),
    (AppRoutes.effort('blog'), 'Five posts online'),
    (AppRoutes.history, 'Swim 1 km'),
  ]) {
    testWidgets('$path recovers when saved data would not open', (
      tester,
    ) async {
      var locked = true;
      final database = await memoryDatabase(
        goals: testGoals,
        tasks: testTasks,
        efforts: testEfforts,
      );
      await pumpApp(
        tester,
        size: tall,
        openDatabase: () async =>
            locked ? throw StateError('locked') : database,
      );
      await go(tester, path);
      expect(find.textContaining('Could not load'), findsOneWidget);
      expect(find.text(content), findsNothing);
      locked = false;
      await tap(tester, find.text('Try again'));
      expect(find.text(content), findsOneWidget);
    });
  }
}
