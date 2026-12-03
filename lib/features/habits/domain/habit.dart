import '../../../shared/models/life_area.dart';
import '../../../shared/utils/dates.dart';

class Habit {
  Habit({
    required this.id,
    required this.title,
    required this.area,
    required this.weeklyTarget,
    Iterable<DateTime> doneOn = const [],
  }) : doneOn = {for (final day in doneOn) dateOnly(day)};

  final String id;
  final String title;
  final LifeArea area;

  /// How many days a week this is meant to happen.
  final int weeklyTarget;
  final Set<DateTime> doneOn;

  bool isDoneOn(DateTime day) => doneOn.contains(dateOnly(day));

  int countInWeekOf(DateTime day) => weekOf(day).where(isDoneOn).length;

  bool targetMetInWeekOf(DateTime day) => countInWeekOf(day) >= weeklyTarget;

  Habit toggledOn(DateTime day) {
    final date = dateOnly(day);
    return Habit(
      id: id,
      title: title,
      area: area,
      weeklyTarget: weeklyTarget,
      doneOn: doneOn.contains(date)
          ? doneOn.where((other) => other != date)
          : [...doneOn, date],
    );
  }
}

abstract interface class HabitRepository {
  Future<List<Habit>> all();
}
