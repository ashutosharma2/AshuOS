import 'package:ashuos/features/goals/data/sample_goal_repository.dart';
import 'package:ashuos/features/goals/domain/goal.dart';
import 'package:ashuos/features/habits/data/sample_habit_repository.dart';
import 'package:ashuos/features/habits/domain/habit.dart';
import 'package:ashuos/features/home/data/sample_day_repository.dart';
import 'package:ashuos/features/home/domain/day.dart';
import 'package:ashuos/features/home/domain/duration_text.dart';
import 'package:ashuos/features/memories/data/sample_memory_repository.dart';
import 'package:ashuos/features/memories/domain/memory.dart';
import 'package:ashuos/features/profile/data/sample_stat_repository.dart';
import 'package:ashuos/features/profile/domain/character_stat.dart';
import 'package:ashuos/shared/models/life_area.dart';
import 'package:ashuos/shared/utils/dates.dart';
import 'package:flutter_test/flutter_test.dart';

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

    test('moving by days crosses months and years', () {
      expect(addDays(DateTime(2026, 12, 31), 1), DateTime(2027));
      expect(addDays(DateTime(2028, 3), -1), DateTime(2028, 2, 29));
    });
  });

  group('the day plan', () {
    const plan = DayPlan(
      focus: 'Focus',
      schedule: [],
      tasks: [
        DayTask(
          id: 'a',
          title: 'A',
          area: LifeArea.physical,
          minutes: 30,
          isPriority: true,
        ),
        DayTask(
          id: 'b',
          title: 'B',
          area: LifeArea.intellect,
          minutes: 45,
          isDone: true,
        ),
      ],
    );

    test('counts what is done and what time is left', () {
      expect(plan.doneCount, 1);
      expect(plan.minutesLeft, 30);
      expect(plan.priorities.single.id, 'a');
      expect(plan.others.single.id, 'b');
    });

    test('ticking changes one task, and ticking again undoes it', () {
      final ticked = plan.withTaskToggled('a');
      expect(ticked.doneCount, 2);
      expect(ticked.minutesLeft, 0);
      expect(plan.doneCount, 1, reason: 'the old plan is unchanged');
      expect(ticked.withTaskToggled('a').doneCount, 1);
    });

    test('ticking an unknown task changes nothing', () {
      expect(plan.withTaskToggled('zzz').doneCount, 1);
    });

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

  group('goals', () {
    Goal goal(List<bool> done) => Goal(
      id: 'g',
      title: 'G',
      why: 'W',
      area: LifeArea.intellect,
      milestones: [
        for (final (i, isDone) in done.indexed)
          Milestone(title: 'M$i', doneWhen: 'D', isDone: isDone),
      ],
    );

    test('progress is finished milestones out of all of them', () {
      expect(goal([true, false, false, true]).progress, 0.5);
      expect(goal([true, true]).progress, 1);
      expect(goal([false]).progress, 0);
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
        [
          for (final t in (await const SampleDayRepository().planFor(
            today,
          )).tasks)
            t.id,
        ],
        [for (final g in await SampleGoalRepository(today).all()) g.id],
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

    test('schedule blocks end after they start', () async {
      final plan = await const SampleDayRepository().planFor(today);
      for (final block in plan.schedule) {
        expect(block.end.isAfter(block.start), isTrue);
      }
    });
  });
}
