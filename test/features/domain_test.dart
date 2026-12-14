import 'package:ashuos/core/utils/check_text.dart';
import 'package:ashuos/features/goals/data/goal_record.dart';
import 'package:ashuos/features/goals/domain/goal.dart';
import 'package:ashuos/features/habits/data/sample_habit_repository.dart';
import 'package:ashuos/features/habits/domain/habit.dart';
import 'package:ashuos/features/memories/data/sample_memory_repository.dart';
import 'package:ashuos/features/memories/domain/memory.dart';
import 'package:ashuos/features/profile/data/sample_stat_repository.dart';
import 'package:ashuos/features/profile/domain/character_stat.dart';
import 'package:ashuos/features/tasks/data/task_record.dart';
import 'package:ashuos/features/tasks/domain/duration_text.dart';
import 'package:ashuos/features/tasks/domain/task.dart';
import 'package:ashuos/features/tasks/domain/task_lists.dart';
import 'package:ashuos/shared/models/life_area.dart';
import 'package:ashuos/shared/utils/dates.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';

final today = DateTime(2026, 12, 3, 18, 30); // A Thursday.

void main() {
  group('dates', () {
    test('a week runs Monday to Sunday', () {
      for (final day in [
        DateTime(2026, 11, 30), // Monday
        today,
        DateTime(2026, 12, 6), // Sunday
      ]) {
        final week = weekOf(day);
        expect(week, hasLength(7));
        expect(week.first, DateTime(2026, 11, 30));
        expect(week.last, DateTime(2026, 12, 6));
      }
    });

    test('days between counts calendar days, not hours', () {
      expect(
        daysBetween(DateTime(2026, 12, 3, 23, 59), DateTime(2026, 12, 4)),
        1,
      );
      expect(daysBetween(today, today), 0);
      expect(daysBetween(DateTime(2027), DateTime(2026, 12, 25)), -7);
      // Clocks change in between in many places.
      expect(daysBetween(DateTime(2026, 3), DateTime(2026, 12)), 275);
    });

    test('moving by days crosses months and years', () {
      expect(addDays(DateTime(2026, 12, 31), 1), DateTime(2027));
      expect(addDays(DateTime(2028, 3), -1), DateTime(2028, 2, 29));
    });
  });

  group('durations', () {
    for (final (minutes, text) in [
      (0, '0 min'),
      (59, '59 min'),
      (60, '1 h'),
      (95, '1 h 35 min'),
      (120, '2 h'),
    ]) {
      test('$minutes minutes reads "$text"', () {
        expect(durationText(minutes), text);
      });
    }
  });

  group('titles and notes', () {
    test('a title needs something in it, and not too much', () {
      expect(titleProblem('Swim'), isNull);
      expect(titleProblem('   '), 'Give it a name.');
      expect(titleProblem('a' * 120), isNull);
      expect(titleProblem(' ${'a' * 120} '), isNull);
      expect(
        titleProblem('a' * 121),
        'That is 121 characters. Shorten it to 120.',
      );
    });

    test('a long text is cut at a word', () {
      expect(shorten('Swim', 10), 'Swim');
      expect(shorten('Swim ten laps', 13), 'Swim ten laps');
      expect(shorten('Swim ten laps', 12), 'Swim ten…');
      expect(shorten('Swimming', 5), 'Swim…', reason: 'one word only');
    });

    test('a note can be empty', () {
      expect(noteProblem(''), isNull);
      expect(noteProblem('a' * 1001), contains('Shorten it to 1000'));
    });
  });

  group('today', () {
    List<String> ids(Iterable<Task> tasks) => [for (final t in tasks) t.id];

    test('sorts tasks into what to do first, today and any day', () {
      final found = TodayTasks(testTasks, testNow);
      expect(ids(found.first), ['draft', 'swim']);
      expect(ids(found.others), ['chapter', 'budget']);
      expect(ids(found.anyDay), ['call']);
      expect(found.doneCount, 1);
      expect(found.total, 4);
      expect(found.minutesLeft, 105);
      expect(found.someUnknown, isFalse);
    });

    test('leaves out later days and what was finished before today', () {
      final found = TodayTasks([
        testTask('later', day: addDays(testToday, 1)),
        testTask('old', day: testToday, completedAt: DateTime(2026, 12, 2, 23)),
        testTask('old any', completedAt: DateTime(2026, 12, 2, 23)),
      ], testNow);
      expect(found.isEmpty, isTrue);
    });

    test('a task finished today stays where it was', () {
      final done = DateTime(2026, 12, 3, 8);
      final found = TodayTasks([
        testTask('any', completedAt: done),
        testTask('overdue', day: DateTime(2026, 12), completedAt: done),
        testTask('early', day: DateTime(2026, 12, 9), completedAt: done),
      ], testNow);
      expect(ids(found.anyDay), ['any']);
      expect(ids(found.others), ['overdue', 'early']);
      expect(found.doneCount, 2);
    });

    test('says when an estimate is missing', () {
      final found = TodayTasks([
        testTask('a', day: testToday, minutes: 20),
        testTask('b', day: testToday),
      ], testNow);
      expect(found.minutesLeft, 20);
      expect(found.someUnknown, isTrue);
    });
  });

  group('task lists', () {
    List<String> ids(Iterable<Task> tasks) => [for (final t in tasks) t.id];

    test('to do: the soonest first, then those without a day', () {
      expect(ids(openTasks(testTasks)), [
        'budget',
        'draft',
        'swim',
        'boots',
        'call',
      ]);
      expect(ids(openTasks(testTasks, area: LifeArea.physical)), ['swim']);
    });

    test('on the same day, what to do first comes first', () {
      final found = openTasks([
        testTask('a', day: testToday),
        testTask('b', day: testToday, isPriority: true, createdMinute: 5),
      ]);
      expect(ids(found), ['b', 'a']);
    });

    test('done: the latest first', () {
      expect(ids(doneTasks(testTasks)), ['chapter', 'notes']);
    });

    test('a goal’s tasks: to do, then done, and nobody else’s', () {
      final found = tasksOfGoal([
        ...testTasks,
        testTask('more', goalId: 'read'),
      ], 'read');
      expect(ids(found), ['more', 'chapter', 'notes']);
    });

    test('finishing and reopening keeps everything else', () {
      final task = testTasks[1];
      final reopened = task.finished(testNow).finished(null);
      expect(task.finished(testNow).isDoneOn(testToday), isTrue);
      expect(taskToRecord(reopened), taskToRecord(task));
    });
  });

  group('goals', () {
    Goal goal(List<bool> done) => Goal(
      id: 'g',
      title: 'G',
      area: LifeArea.intellect,
      createdAt: testNow,
      milestones: [
        for (final (i, isDone) in done.indexed)
          Milestone(
            id: 'm$i',
            title: 'M$i',
            completedAt: isDone ? testNow : null,
          ),
      ],
    );

    test('progress is finished milestones out of all of them', () {
      expect(goal([true, false, false, true]).progress, 0.5);
      expect(goal([true, true]).progress, 1);
      expect(goal([false]).progress, 0);
      expect(goal([false]).progressText, '0 of 1 milestone');
    });

    test('a goal without milestones has no progress', () {
      expect(goal([]).progress, 0);
      expect(goal([]).next, isNull);
      expect(goal([]).progressText, 'No milestones yet');
    });

    test('next is the first unfinished milestone', () {
      expect(goal([true, false, false]).next!.title, 'M1');
      expect(goal([true, true]).next, isNull);
    });

    test('a milestone can be added, changed in place and removed', () {
      final added = goal([true])
          .withMilestone(const Milestone(id: 'new', title: 'New'));
      expect([for (final m in added.milestones) m.id], ['m0', 'new']);
      final changed = added.withMilestone(
        const Milestone(id: 'm0', title: 'Renamed'),
      );
      expect([for (final m in changed.milestones) m.id], ['m0', 'new']);
      expect(changed.milestone('m0')!.title, 'Renamed');
      expect(changed.withoutMilestone('m0').milestones.single.id, 'new');
    });

    test('finishing and reopening keeps everything else', () {
      final read = testGoals.first;
      expect(read.finished(testNow).isDone, isTrue);
      expect(
        goalToRecord(read.finished(testNow).finished(null)),
        goalToRecord(read),
      );
    });
  });

  group('habits', () {
    Habit habit(List<DateTime> days) => Habit(
      id: 'h',
      title: 'H',
      area: LifeArea.physical,
      weeklyTarget: 2,
      doneOn: days,
    );

    test('only this week counts, at any time of day', () {
      final h = habit([
        DateTime(2026, 11, 29, 23), // last week's Sunday
        DateTime(2026, 11, 30, 6),
        DateTime(2026, 12, 3, 22),
      ]);
      expect(h.countInWeekOf(today), 2);
      expect(h.targetMetInWeekOf(today), isTrue);
    });

    test('the same day twice counts once', () {
      final h = habit([DateTime(2026, 12, 3, 8), DateTime(2026, 12, 3, 20)]);
      expect(h.countInWeekOf(today), 1);
    });

    test('marking a day twice puts it back', () {
      final marked = habit([]).toggledOn(today);
      expect(marked.isDoneOn(DateTime(2026, 12, 3)), isTrue);
      expect(marked.toggledOn(today).doneOn, isEmpty);
    });
  });

  group('finding memories', () {
    Memory memory(String id, int day, LifeArea area, [String? place]) => Memory(
      id: id,
      title: 'Title $id',
      story: 'A walk in the rain',
      date: DateTime(2026, 1, day),
      area: area,
      place: place,
    );
    final all = [
      memory('a', 1, LifeArea.exploration, 'The hills'),
      memory('b', 3, LifeArea.expression),
      memory('c', 2, LifeArea.exploration),
    ];
    List<String> ids(List<Memory> found) => [for (final m in found) m.id];

    test('newest first, and the original list is left alone', () {
      expect(ids(findMemories(all)), ['b', 'c', 'a']);
      expect(ids(all), ['a', 'b', 'c']);
    });

    test('area and words narrow it together', () {
      expect(ids(findMemories(all, area: LifeArea.exploration)), ['c', 'a']);
      expect(ids(findMemories(all, query: 'HILLS  rain')), ['a']);
      expect(findMemories(all, query: 'desert'), isEmpty);
      expect(
        findMemories(all, query: 'hills', area: LifeArea.expression),
        isEmpty,
      );
    });

    test('spaces alone find everything', () {
      expect(findMemories(all, query: '   '), hasLength(3));
    });
  });

  group('stats', () {
    CharacterStat stat(LifeArea area, StatPriority priority, int weight) =>
        CharacterStat(
          area: area,
          level: 1,
          progress: 0,
          priority: priority,
          weight: weight,
        );

    test('are grouped by priority, the most important first', () {
      final found = statsWith(StatPriority.primary, [
        stat(LifeArea.physical, StatPriority.primary, 10),
        stat(LifeArea.career, StatPriority.maintenance, 90),
        stat(LifeArea.intellect, StatPriority.primary, 20),
      ]);
      expect(
        [for (final s in found) s.area],
        [LifeArea.intellect, LifeArea.physical],
      );
    });
  });

  group('sample content', () {
    test('attention adds up to 100% and covers every area once', () async {
      final stats = await const SampleStatRepository().all();
      expect(stats.fold(0, (sum, s) => sum + s.weight), 100);
      expect({for (final s in stats) s.area}, LifeArea.values.toSet());
      expect(stats, hasLength(LifeArea.values.length));
    });

    test('ids are unique', () async {
      for (final ids in [
        [for (final h in await SampleHabitRepository(today).all()) h.id],
        [for (final m in await SampleMemoryRepository(today).all()) m.id],
      ]) {
        expect(ids.toSet(), hasLength(ids.length));
      }
    });

    test('nothing has happened in the future', () async {
      for (final habit in await SampleHabitRepository(today).all()) {
        expect(habit.doneOn.any((day) => day.isAfter(today)), isFalse);
      }
      for (final memory in await SampleMemoryRepository(today).all()) {
        expect(memory.date.isAfter(today), isFalse);
      }
    });
  });
}
