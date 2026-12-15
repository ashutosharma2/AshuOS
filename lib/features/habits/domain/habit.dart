import '../../../shared/models/life_area.dart';
import '../../../shared/utils/dates.dart';

/// The days of the week in a few letters, Monday first.
const weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// The most steps one session can have.
const maxSteps = 6;

/// Something done again and again on chosen days. It can be part of a system
/// (ADR-007), and then it has that system's goal.
class Habit {
  Habit({
    required this.id,
    required this.title,
    required this.area,
    required Iterable<int> days,
    required this.createdAt,
    this.effortId,
    this.minutes,
    this.steps = const [],
    this.smallVersion = '',
    Map<DateTime, DateTime> doneOn = const {},
  }) : days = {...days},
       doneOn = {
         for (final MapEntry(key: day, value: at) in doneOn.entries)
           dateOnly(day): at,
       };

  final String id;
  final String title;
  final LifeArea area;

  /// The days it is planned for, where 1 is Monday.
  final Set<int> days;

  /// The system it is part of.
  final String? effortId;

  /// How long one session takes.
  final int? minutes;

  /// What to do each time, in order.
  final List<String> steps;

  /// A tiny version for a hard day. Doing it counts just the same.
  final String smallVersion;
  final DateTime createdAt;

  /// The days it was done, and when each was ticked.
  final Map<DateTime, DateTime> doneOn;

  /// How many times a week it is meant to happen.
  int get weeklyTarget => days.length;

  bool isDoneOn(DateTime day) => doneOn.containsKey(dateOnly(day));

  int countInWeekOf(DateTime day) => weekOf(day).where(isDoneOn).length;

  bool targetMetInWeekOf(DateTime day) => countInWeekOf(day) >= weeklyTarget;

  /// Whether it belongs on this day's list. A session done on another day
  /// counts too, so a full week asks for nothing more.
  bool isForDay(DateTime day) =>
      isDoneOn(day) || (days.contains(day.weekday) && !targetMetInWeekOf(day));

  String get daysText => daysIn(days);

  /// Done on [day], ticked at [at], or not done when that is null.
  Habit ticked(DateTime day, DateTime? at) => Habit(
    id: id,
    title: title,
    area: area,
    days: days,
    effortId: effortId,
    minutes: minutes,
    steps: steps,
    smallVersion: smallVersion,
    createdAt: createdAt,
    doneOn: {
      for (final entry in doneOn.entries)
        if (entry.key != dateOnly(day)) entry.key: entry.value,
      dateOnly(day): ?at,
    },
  );
}

/// Days of the week in words, where 1 is Monday.
String daysIn(Iterable<int> days) => days.toSet().length == 7
    ? 'Every day'
    : [
        for (final (i, name) in weekdayNames.indexed)
          if (days.contains(i + 1)) name,
      ].join(', ');

/// Every habit grouped by area of life, the way the month grid shows them.
List<Habit> byArea(List<Habit> habits) => [...habits]
  ..sort((a, b) {
    final area = a.area.index - b.area.index;
    return area != 0 ? area : a.createdAt.compareTo(b.createdAt);
  });

/// How many days of [month] the habit was done.
int countInMonthOf(Habit habit, DateTime month) => habit.doneOn.keys
    .where((day) => day.year == month.year && day.month == month.month)
    .length;

/// One system's habits, in the order they were added.
List<Habit> habitsOfEffort(List<Habit> habits, String effortId) => [
  for (final habit in habits)
    if (habit.effortId == effortId) habit,
];

/// How a system's week is going, in a few words.
String weekNote(List<Habit> habits, DateTime now) {
  if (habits.isEmpty) return 'No routine yet';
  var done = 0;
  var target = 0;
  for (final habit in habits) {
    // One habit done extra does not make up for another.
    done += habit.countInWeekOf(now).clamp(0, habit.weeklyTarget);
    target += habit.weeklyTarget;
  }
  return '$done of $target this week';
}

abstract interface class HabitRepository {
  /// Every habit, the oldest first.
  Future<List<Habit>> all();

  /// Adds the habit, or replaces the one with the same id.
  Future<void> save(Habit habit);

  /// Removes the habit. The history keeps the days it was done.
  Future<void> delete(String id);
}
