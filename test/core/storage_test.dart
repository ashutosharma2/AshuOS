import 'dart:async';
import 'dart:io';

import 'package:ashuos/core/storage/app_database.dart';
import 'package:ashuos/core/storage/open_database_io.dart';
import 'package:ashuos/core/storage/record_dates.dart';
import 'package:ashuos/features/goals/data/goal_record.dart';
import 'package:ashuos/features/goals/data/local_goal_repository.dart';
import 'package:ashuos/features/goals/domain/goal.dart';
import 'package:ashuos/features/tasks/data/local_task_repository.dart';
import 'package:ashuos/features/tasks/data/task_record.dart';
import 'package:ashuos/features/tasks/domain/task.dart';
import 'package:ashuos/shared/models/life_area.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

import '../fixtures.dart';

void main() {
  group('a saved record', () {
    test('keeps everything about a goal', () {
      for (final goal in [
        ...testGoals,
        testGoals.first.finished(DateTime(2026, 12, 2, 7)),
      ]) {
        final record = goalToRecord(goal);
        expect(goalToRecord(goalFromRecord(goal.id, record)), record);
      }
    });

    test('keeps everything about a task', () {
      for (final task in testTasks) {
        final record = taskToRecord(task);
        expect(taskToRecord(taskFromRecord(task.id, record)), record);
      }
    });

    test('a day stays the same day, and a moment the same moment', () {
      final day = DateTime(2026, 1, 5);
      expect(dayToRecord(day), '2026-01-05');
      expect(dayFromRecord('2026-01-05'), day);
      final moment = DateTime(2026, 12, 3, 23, 59, 58);
      expect(momentToRecord(moment), endsWith('Z'));
      expect(momentFromRecord(momentToRecord(moment)), moment);
    });

    test('names of life areas never change, because they are saved', () {
      expect(
        [for (final area in LifeArea.values) area.name],
        [
          'physical',
          'intellect',
          'discipline',
          'expression',
          'creativity',
          'exploration',
          'career',
          'financial',
        ],
      );
    });

    test('that cannot be read is an error, not a guess', () {
      final record = taskToRecord(testTasks.first);
      expect(
        () => taskFromRecord('x', {...record, 'area': 'no such area'}),
        throwsArgumentError,
      );
    });
  });

  group('in memory', () {
    late Database database;
    late LocalGoalRepository goals;
    late LocalTaskRepository tasks;

    setUp(() async {
      database = await newDatabaseFactoryMemory().openDatabase('test');
      goals = LocalGoalRepository(database);
      tasks = LocalTaskRepository(database);
      for (final goal in testGoals.reversed) {
        await goals.save(goal);
      }
      for (final task in testTasks.reversed) {
        await tasks.save(task);
      }
    });
    tearDown(() => database.close());

    Future<Task> task(String id) async =>
        (await tasks.all()).singleWhere((t) => t.id == id);

    test('starts with nothing', () async {
      final empty = await newDatabaseFactoryMemory().openDatabase('empty');
      expect(await LocalGoalRepository(empty).all(), isEmpty);
      expect(await LocalTaskRepository(empty).all(), isEmpty);
    });

    test('lists the oldest first', () async {
      expect(
        [for (final g in await goals.all()) g.id],
        ['read', 'swim', 'trek'],
      );
      expect(
        [for (final t in await tasks.all()) t.id],
        [for (final t in testTasks) t.id],
      );
    });

    test('saving the same id replaces, and never duplicates', () async {
      await tasks.save(testTask('call', title: 'Call the shop'));
      expect(await tasks.all(), hasLength(testTasks.length));
      expect((await task('call')).title, 'Call the shop');
    });

    test('deleting a goal keeps its tasks, without a goal', () async {
      await goals.delete('read');
      expect([for (final g in await goals.all()) g.id], ['swim', 'trek']);
      expect(await tasks.all(), hasLength(testTasks.length));
      final chapter = await task('chapter');
      expect(chapter.goalId, isNull);
      expect(chapter.milestoneId, isNull);
      expect(chapter.isDone, isTrue, reason: 'what was done stays done');
      expect((await task('swim')).goalId, 'swim', reason: 'another goal');
    });

    test('removing a milestone unlinks only its tasks', () async {
      final read = (await goals.all()).first;
      await goals.save(read.withoutMilestone('next'));
      final chapter = await task('chapter');
      expect(chapter.goalId, 'read');
      expect(chapter.milestoneId, isNull);
      expect((await task('swim')).milestoneId, 'two');
    });

    test('saving a goal leaves its tasks’ links alone', () async {
      await goals.save(testGoals.first);
      expect((await task('chapter')).milestoneId, 'next');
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

    Future<void> write() async {
      final database = await openDatabaseFile(file);
      await LocalGoalRepository(database).save(testGoals.first);
      await LocalTaskRepository(database).save(testTasks.first);
      await LocalTaskRepository(database).save(testTasks.last);
      await database.close();
    }

    Future<(List<Goal>, List<Task>)> read() async {
      final database = await openDatabaseFile(file);
      final found = (
        await LocalGoalRepository(database).all(),
        await LocalTaskRepository(database).all(),
      );
      await database.close();
      return found;
    }

    test('everything is still there after a restart', () async {
      await write();
      final (goals, tasks) = await read();
      expect(goalToRecord(goals.single), goalToRecord(testGoals.first));
      expect([for (final t in tasks) t.id], ['draft', 'notes']);
    });

    test('half a line from an interrupted save is cut off, and a copy is '
        'kept', () async {
      await write();
      final whole = await file.readAsString();
      await file.writeAsString('$whole{"key":"broken","store":"ta');
      final damaged = await file.readAsString();

      final (goals, tasks) = await read();
      expect(goals, hasLength(1));
      expect(tasks, hasLength(2));
      expect(await File('${file.path}.damaged').readAsString(), damaged);

      // And saving still works afterwards.
      final database = await openDatabaseFile(file);
      await LocalTaskRepository(database).save(testTask('new'));
      await database.close();
      expect((await read()).$2, hasLength(3));
    });

    test('half of a letter is cut off too', () async {
      await write();
      final bytes = await file.readAsBytes();
      await file.writeAsBytes([...bytes, 0x7B, 0x22, 0xE2, 0x80]);
      expect((await read()).$2, hasLength(2));
    });

    test('a whole last line without its ending is kept', () async {
      await write();
      final whole = await file.readAsString();
      await file.writeAsString(whole.trimRight());
      expect((await read()).$2, hasLength(2));
      expect(await File('${file.path}.damaged').exists(), isFalse);

      final database = await openDatabaseFile(file);
      await LocalTaskRepository(database).save(testTask('new'));
      await database.close();
      expect((await read()).$2, hasLength(3));
    });

    test(
      'damage anywhere else is an error, and the file is left alone',
      () async {
        await write();
        final lines = await file.readAsLines();
        lines[1] = lines[1].substring(0, 12);
        await file.writeAsString('${lines.join('\n')}\n');
        final damaged = await file.readAsString();

        await expectLater(openDatabaseFile(file), throwsFormatException);
        expect(await file.readAsString(), damaged);
      },
    );

    test('a damaged first line is an error, not an empty start', () async {
      await file.writeAsString('not a database\n');
      await expectLater(openDatabaseFile(file), throwsFormatException);
      expect(await file.readAsString(), 'not a database\n');
    });
  });

  group('changes', () {
    test('run one at a time, in order', () async {
      final queue = ChangeQueue();
      final log = <String>[];
      final gate = Completer<void>();
      final first = queue.run(() async {
        log.add('first starts');
        await gate.future;
        log.add('first ends');
      });
      final second = queue.run(() async => log.add('second'));
      await Future<void>.delayed(Duration.zero);
      expect(log, ['first starts']);
      gate.complete();
      await Future.wait([first, second]);
      expect(log, ['first starts', 'first ends', 'second']);
    });

    test(
      'a failed change reports its error and lets the next one run',
      () async {
        final queue = ChangeQueue();
        final failing = queue.run<int>(() async => throw StateError('no'));
        final next = queue.run(() async => 7);
        await expectLater(failing, throwsStateError);
        expect(await next, 7);
      },
    );
  });
}
