import 'dart:io';

import 'package:ashuos/core/router/app_router.dart';
import 'package:ashuos/core/router/destinations.dart';
import 'package:ashuos/core/storage/app_database.dart';
import 'package:ashuos/core/storage/open_database_io.dart';
import 'package:ashuos/features/goals/data/goal_record.dart';
import 'package:ashuos/features/goals/data/local_goal_repository.dart';
import 'package:ashuos/features/history/data/history_store.dart';
import 'package:ashuos/features/history/domain/done_entry.dart';
import 'package:ashuos/features/history/presentation/history_providers.dart';
import 'package:ashuos/features/tasks/data/local_task_repository.dart';
import 'package:ashuos/features/tasks/data/task_record.dart';
import 'package:ashuos/shared/models/life_area.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast.dart' hide Finder;

import '../fixtures.dart';
import '../helpers.dart';

/// Everything in [testGoals] and [testTasks] that is finished.
const finishedKeys = {
  'task-chapter',
  'task-notes',
  'milestone-choose',
  'milestone-first',
  'milestone-one',
};

Future<Map<String, DoneEntry>> historyIn(Database database) async => {
  for (final entry in await LocalHistoryRepository(database).all())
    entry.key: entry,
};

/// Cannot be read until told otherwise.
class StuckHistory implements HistoryRepository {
  bool stuck = true;

  @override
  Future<List<DoneEntry>> all() async =>
      stuck ? throw StateError('unreadable') : [];

  @override
  Future<void> remove(DoneEntry entry) => throw UnimplementedError();
}

void main() {
  setUpAll(loadInter);

  group('saving', () {
    late Database database;
    late LocalGoalRepository goals;
    late LocalTaskRepository tasks;

    setUp(() async {
      database = await memoryDatabase();
      goals = LocalGoalRepository(database);
      tasks = LocalTaskRepository(database);
    });
    tearDown(() => database.close());

    final open = testTask(
      'run',
      title: 'Run 5 km',
      area: LifeArea.physical,
      goalId: 'swim',
      minutes: 30,
    );
    final monday = DateTime(2026, 12, 7, 8);
    final friday = DateTime(2026, 12, 11, 20);

    test('an open task has no entry', () async {
      await tasks.save(open);
      expect(await historyIn(database), isEmpty);
    });

    test('finishing a task adds one entry with its details', () async {
      await tasks.save(open.finished(monday));
      final entry = (await historyIn(database)).values.single;
      expect(entry.kind, DoneKind.task);
      expect(entry.id, 'run');
      expect(entry.title, 'Run 5 km');
      expect(entry.at, monday);
      expect(entry.area, LifeArea.physical);
      expect(entry.goalId, 'swim');
      expect(entry.minutes, 30);
    });

    test('saving a finished task again never counts it twice', () async {
      for (var i = 0; i < 3; i++) {
        await tasks.save(open.finished(monday));
      }
      expect(await historyIn(database), hasLength(1));
    });

    test('undoing takes it out, and finishing again counts once', () async {
      await tasks.save(open.finished(monday));
      await tasks.save(open);
      expect(await historyIn(database), isEmpty);
      await tasks.save(open.finished(friday));
      expect((await historyIn(database)).values.single.at, friday);
    });

    test('correcting a finished task corrects its entry', () async {
      await tasks.save(open.finished(monday));
      await tasks.save(
        testTask(
          'run',
          title: 'Run 6 km',
          area: LifeArea.discipline,
          completedAt: monday,
        ),
      );
      final entry = (await historyIn(database)).values.single;
      expect(entry.title, 'Run 6 km');
      expect(entry.area, LifeArea.discipline);
      expect(entry.at, monday);
    });

    test('goals and milestones each have their own entry', () async {
      final swim = testGoals[1];
      await goals.save(swim);
      expect((await historyIn(database)).keys, {'milestone-one'});
      await goals.save(swim.finished(friday));
      final history = await historyIn(database);
      expect(history.keys, {'milestone-one', 'goal-swim'});
      expect(history['milestone-one']!.goalId, 'swim');
      expect(history['milestone-one']!.area, LifeArea.physical);
      expect(history['goal-swim']!.goalId, isNull);
      await goals.save(swim);
      expect((await historyIn(database)).keys, {'milestone-one'});
    });

    test('what was finished stays when the thing is deleted', () async {
      await goals.save(testGoals[1].finished(friday));
      await tasks.save(open.finished(monday));
      await tasks.delete('run');
      await goals.delete('swim');
      expect((await historyIn(database)).keys, {
        'milestone-one',
        'goal-swim',
        'task-run',
      });
      expect(await goals.all(), isEmpty);
    });

    test('a removed milestone stays too', () async {
      await goals.save(testGoals[1]);
      await goals.save(testGoals[1].withoutMilestone('one'));
      expect((await historyIn(database)).keys, {'milestone-one'});
    });

    test('a task that outlives its goal loses the link here as well', () async {
      await goals.save(testGoals[1]);
      await tasks.save(open.finished(monday));
      await goals.delete('swim');
      expect((await historyIn(database))['task-run']!.goalId, isNull);
    });

    test('names of kinds never change, because they are saved', () {
      expect(
        [for (final kind in DoneKind.values) kind.name],
        ['task', 'milestone', 'goal', 'project', 'habit'],
      );
    });
  });

  group('catching up', () {
    /// Saved as it was before the history existed.
    Future<Database> older() async {
      final database = await memoryDatabase();
      for (final goal in testGoals) {
        await Stores.goals.record(goal.id).put(database, goalToRecord(goal));
      }
      for (final task in testTasks) {
        await Stores.tasks.record(task.id).put(database, taskToRecord(task));
      }
      return database;
    }

    test('adds everything finished before, once, at its own time', () async {
      final database = await older();
      expect(await historyIn(database), isEmpty);
      await fillHistory(database);
      await fillHistory(database);
      final history = await historyIn(database);
      expect(history.keys.toSet(), finishedKeys);
      expect(history['task-notes']!.at, DateTime(2026, 11, 28, 20));
      expect(history['milestone-first']!.at, DateTime(2026, 11, 20, 10));
    });

    test('mends what an interrupted save left wrong', () async {
      final database = await older();
      await fillHistory(database);
      // One entry was never written, and one was never taken out.
      await Stores.history.record('task-notes').delete(database);
      await Stores.tasks
          .record('chapter')
          .put(database, taskToRecord(testTasks[2].finished(null)));
      await fillHistory(database);
      expect(
        (await historyIn(database)).keys.toSet(),
        {...finishedKeys}..remove('task-chapter'),
      );
    });

    test('leaves entries for deleted things alone', () async {
      final database = await older();
      await fillHistory(database);
      await LocalTaskRepository(database).delete('notes');
      await fillHistory(database);
      expect((await historyIn(database)).keys, contains('task-notes'));
    });
  });

  group('on disk', () {
    late Directory folder;
    late File file;

    setUp(() async {
      folder = await Directory.systemTemp.createTemp('ashuos_test');
      file = File('${folder.path}/ashuos.db');
    });
    tearDown(() => folder.delete(recursive: true));

    test('a file from before the history opens and catches up', () async {
      // Copied from version 1 of the saved format. Never update this text to
      // make the test pass: real files look like this.
      await file.writeAsString(
        '{"version":1,"sembast":1}\n'
        '{"key":"g1","store":"goals","value":{"title":"Learn to sail",'
        '"why":"","area":"exploration","createdAt":"2026-12-03T10:00:00.000Z",'
        '"targetDate":null,"completedAt":null,"milestones":[{"id":"m1",'
        '"title":"First course","doneWhen":"",'
        '"completedAt":"2026-12-04T10:00:00.000Z"}]}}\n'
        '{"key":"t1","store":"tasks","value":{"title":"Find a club",'
        '"area":null,"goalId":"g1","milestoneId":"m1","day":null,'
        '"minutes":null,"isPriority":false,'
        '"createdAt":"2026-12-03T11:00:00.000Z",'
        '"completedAt":"2026-12-03T12:00:00.000Z"}}\n',
      );
      final database = await openDatabaseFile(file);
      await fillHistory(database);
      await database.close();

      final reopened = await openDatabaseFile(file);
      final history = await historyIn(reopened);
      expect(history.keys.toSet(), {'milestone-m1', 'task-t1'});
      expect(history['task-t1']!.at.toUtc(), DateTime.utc(2026, 12, 3, 12));
      await reopened.close();
    });

    test('opening again writes nothing when nothing is missing', () async {
      final database = await openDatabaseFile(file);
      await LocalTaskRepository(database).save(testTasks.last);
      await database.close();
      final before = await file.readAsString();
      final reopened = await openDatabaseFile(file);
      await fillHistory(reopened);
      await reopened.close();
      expect(await file.readAsString(), before);
    });

    test('it can be opened again while it is still closing', () async {
      final first = await openDatabaseFile(file);
      await LocalTaskRepository(first).save(testTasks.last);
      final closing = first.close();
      final second = await openDatabaseFile(file);
      await closing;
      await LocalTaskRepository(second).save(testTasks.first);
      expect(await LocalTaskRepository(second).all(), hasLength(2));
      await second.close();
    });
  });

  group('by day', () {
    DoneEntry entry(String id, DateTime at) =>
        DoneEntry(kind: DoneKind.task, id: id, title: id, at: at);

    test('the latest day and the latest thing come first', () {
      final days = byDay([
        entry('a', DateTime(2026, 12, 2)),
        entry('b', DateTime(2026, 12, 3, 0, 1)),
        entry('c', DateTime(2026, 12, 2, 23, 59)),
      ]);
      expect(
        [for (final d in days) d.day],
        [DateTime(2026, 12, 3), DateTime(2026, 12, 2)],
      );
      expect([for (final e in days.last.entries) e.id], ['c', 'a']);
    });

    test('nothing finished means no days', () => expect(byDay([]), isEmpty));
  });

  testWidgets('Profile leads to the history', (tester) async {
    await pumpApp(tester, size: tall);
    await go(tester, Destination.profile.path);
    await tap(tester, find.text('History'));
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Read one chapter on trade routes'), findsOneWidget);
    expect(find.text('Nov 28, 2026'), findsOneWidget);
    expect(find.text('Swim 1,000 m'), findsNothing, reason: 'still to do');
    expect(find.textContaining('Sample content.'), findsNothing);
    await tap(tester, find.widgetWithText(TextButton, 'Profile'));
    expect(find.text('How you are developing over time.'), findsOneWidget);
  });

  testWidgets('ticking shows up in the history, and unticking goes away', (
    tester,
  ) async {
    await pumpApp(tester, size: tall);
    await tap(tester, tick('Swim 1,000 m'));
    await go(tester, AppRoutes.history);
    expect(find.text('Swim 1,000 m'), findsOneWidget);

    await go(tester, Destination.home.path);
    await tap(tester, tick('Swim 1,000 m'));
    await go(tester, AppRoutes.history);
    expect(find.text('Swim 1,000 m'), findsNothing);
  });

  testWidgets('taking out a task opens it again', (tester) async {
    final database = await pumpApp(tester, size: tall);
    const title = 'Read one chapter on trade routes';
    await go(tester, AppRoutes.history);

    await tap(tester, find.byTooltip('Take out $title'));
    expect(find.text('“$title” will go back to not done.'), findsOneWidget);
    await tap(tester, find.text('Cancel'));
    expect(find.text(title), findsOneWidget);

    await tap(tester, find.byTooltip('Take out $title'));
    await tap(tester, find.text('Take out'));
    expect(find.text(title), findsNothing);
    final task = (await LocalTaskRepository(
      database,
    ).all()).singleWhere((t) => t.id == 'chapter');
    expect(task.isDone, isFalse);
  });

  testWidgets('taking out a milestone or a goal opens it again', (
    tester,
  ) async {
    final database = await pumpApp(tester, size: tall);
    await go(tester, AppRoutes.goal('swim'));
    await tap(tester, find.text('Mark goal as finished'));
    await go(tester, AppRoutes.history);

    for (final title in ['Swim 1 km', 'Swim 2 km without stopping']) {
      await tap(tester, find.byTooltip('Take out $title'));
      await tap(tester, find.text('Take out'));
      expect(find.byTooltip('Take out $title'), findsNothing);
    }
    final swim = (await LocalGoalRepository(database).all())[1];
    expect(swim.isDone, isFalse);
    expect(swim.doneCount, 0);
    expect(swim.milestones, hasLength(2));
  });

  testWidgets('a deleted task stays in the history until it is taken out', (
    tester,
  ) async {
    final database = await pumpApp(tester, size: tall);
    const title = 'Read one chapter on trade routes';
    await tap(tester, find.text(title));
    await tap(tester, find.text('Delete task'));
    expect(
      find.text(
        '“$title” will be gone for good. Your history keeps that you '
        'finished it.',
      ),
      findsOneWidget,
    );
    await tap(tester, find.text('Delete'));
    await go(tester, AppRoutes.history);
    expect(find.text(title), findsOneWidget);

    await tap(tester, find.byTooltip('Take out $title'));
    expect(find.textContaining('You deleted this task'), findsOneWidget);
    await tap(tester, find.text('Take out'));
    expect(find.text(title), findsNothing);
    expect((await historyIn(database)).keys, isNot(contains('task-chapter')));

    await restart(tester, database);
    await go(tester, AppRoutes.history);
    expect(find.text(title), findsNothing);
  });

  testWidgets('an open task is deleted without a word about history', (
    tester,
  ) async {
    await pumpApp(tester, size: tall);
    await tap(tester, find.text('Call the library'));
    await tap(tester, find.text('Delete task'));
    expect(find.textContaining('history'), findsNothing);
  });

  testWidgets('an empty history says so', (tester) async {
    await pumpApp(tester, size: tall, database: await memoryDatabase());
    await go(tester, AppRoutes.history);
    expect(find.text('Nothing finished yet'), findsOneWidget);
  });

  testWidgets('a history that cannot be read says so, and recovers', (
    tester,
  ) async {
    final stuck = StuckHistory();
    await pumpApp(
      tester,
      size: tall,
      overrides: [historyRepositoryProvider.overrideWith((ref) => stuck)],
    );
    await go(tester, AppRoutes.history);
    expect(find.text('Could not load your history'), findsOneWidget);
    stuck.stuck = false;
    await tap(tester, find.text('Try again'));
    expect(find.text('Nothing finished yet'), findsOneWidget);
  });

  testWidgets('a long history shows thirty days at a time', (tester) async {
    await pumpApp(
      tester,
      size: const Size(393, 8000),
      database: await memoryDatabase(
        tasks: [
          for (var i = 0; i < 35; i++)
            testTask('$i', completedAt: DateTime(2026, 12, 3 - i, 9)),
        ],
      ),
    );
    await go(tester, AppRoutes.history);
    expect(find.byTooltip('Take out Task 29'), findsOneWidget);
    expect(find.byTooltip('Take out Task 30'), findsNothing);
    await tap(tester, find.text('Show earlier days'));
    expect(find.byTooltip('Take out Task 34'), findsOneWidget);
    expect(find.text('Show earlier days'), findsNothing);
  });
}
