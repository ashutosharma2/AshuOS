import '../../../shared/models/life_area.dart';
import '../domain/day.dart';

/// Invented content, so the design can be judged before real data exists.
class SampleDayRepository implements DayRepository {
  const SampleDayRepository();

  @override
  Future<DayPlan> planFor(DateTime day) async {
    DateTime at(int hour, [int minute = 0]) =>
        DateTime(day.year, day.month, day.day, hour, minute);

    return DayPlan(
      focus: 'Finish the first draft of the climate essay',
      tasks: const [
        DayTask(
          id: 'draft',
          title: 'Write the essay introduction',
          area: LifeArea.expression,
          minutes: 45,
          isPriority: true,
        ),
        DayTask(
          id: 'iam',
          title: 'Study cloud access rules',
          area: LifeArea.career,
          minutes: 40,
          isPriority: true,
        ),
        DayTask(
          id: 'swim',
          title: 'Swim 1,000 m',
          area: LifeArea.physical,
          minutes: 50,
          isPriority: true,
        ),
        DayTask(
          id: 'read',
          title: 'Read one chapter on trade routes',
          area: LifeArea.intellect,
          minutes: 30,
          isDone: true,
        ),
        DayTask(
          id: 'budget',
          title: 'Check this week’s spending',
          area: LifeArea.financial,
          minutes: 10,
        ),
      ],
      schedule: [
        ScheduleBlock(title: 'Lecture', start: at(9), end: at(10, 30)),
        ScheduleBlock(title: 'Writing', start: at(14), end: at(15)),
        ScheduleBlock(title: 'Swimming', start: at(17, 30), end: at(18, 30)),
      ],
    );
  }
}
