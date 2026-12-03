import '../../../shared/models/life_area.dart';
import '../../../shared/utils/dates.dart';
import '../domain/habit.dart';

/// Invented content, so the design can be judged before real data exists.
class SampleHabitRepository implements HabitRepository {
  const SampleHabitRepository(this.today);

  final DateTime today;

  @override
  Future<List<Habit>> all() async {
    List<DateTime> daysAgo(List<int> days) => [
      for (final day in days) addDays(today, -day),
    ];

    return [
      Habit(
        id: 'read',
        title: 'Read for 30 minutes',
        area: LifeArea.intellect,
        weeklyTarget: 5,
        doneOn: daysAgo([0, 1, 2, 4, 5, 7, 8]),
      ),
      Habit(
        id: 'speak',
        title: 'Practise speaking for 20 minutes',
        area: LifeArea.expression,
        weeklyTarget: 6,
        doneOn: daysAgo([1, 2, 3, 6]),
      ),
      Habit(
        id: 'train',
        title: 'Train at the gym',
        area: LifeArea.physical,
        weeklyTarget: 4,
        doneOn: daysAgo([1, 3, 5, 8]),
      ),
      Habit(
        id: 'write',
        title: 'Write something original',
        area: LifeArea.creativity,
        weeklyTarget: 3,
        doneOn: daysAgo([2, 9]),
      ),
    ];
  }
}
