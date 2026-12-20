import '../../../core/storage/record_dates.dart';
import '../../../shared/utils/dates.dart';
import '../../efforts/domain/effort.dart';
import '../../goals/domain/goal.dart';
import '../../history/domain/done_entry.dart';
import '../../tasks/domain/task.dart';

/// The longest a month's theme can be.
const maxThemeLength = 80;

/// A project while it runs through one month, from one day to another.
typedef ProjectSpan = ({Effort project, int from, int to});

/// A goal's target date in one month, or the day it was finished.
typedef GoalMark = ({Goal goal, int day, bool isFinished});

/// One month, put together from what is already saved. Nothing is planned
/// here: it only shows where the plans and the finished things fall.
class MonthView {
  MonthView(
    this.month, {
    required List<Goal> goals,
    required List<Effort> efforts,
    required List<DoneEntry> history,
    required Map<String, String> themes,
    required DateTime now,
    List<Task> tasks = const [],
  }) : theme = themes[monthKey(month)] ?? '',
       done = [
         for (final entry in history)
           if (_isIn(month, entry.at)) entry,
       ],
       planned = [
         for (final task in tasks)
           if (!task.isDone && task.day != null && _isIn(month, task.day!))
             task,
       ]..sort((a, b) => a.day!.compareTo(b.day!)),
       goals = [
         for (final goal in goals)
           if (goal.completedAt ?? goal.targetDate case final day?
               when _isIn(month, day))
             (goal: goal, day: day.day, isFinished: goal.isDone),
       ]..sort((a, b) => a.day.compareTo(b.day)),
       projects = [
         for (final effort in efforts)
           if (effort.kind == EffortKind.project) ?_span(effort, month, now),
       ];

  /// Its first day.
  final DateTime month;

  /// What the month is about, in the person's own words. Can be empty.
  final String theme;

  /// Everything finished in it.
  final List<DoneEntry> done;

  /// Tasks still to do that are planned in it.
  final List<Task> planned;
  final List<GoalMark> goals;
  final List<ProjectSpan> projects;

  int get length => DateTime(month.year, month.month + 1, 0).day;

  /// The days on which something was finished.
  late final Set<int> doneDays = {for (final entry in done) entry.at.day};
}

bool _isIn(DateTime month, DateTime day) =>
    day.year == month.year && day.month == month.month;

/// A project runs from the day it was added to the day it ended. While it is
/// open that is its target date, or today when that has passed or is missing.
ProjectSpan? _span(Effort project, DateTime month, DateTime now) {
  final first = DateTime(month.year, month.month);
  final last = DateTime(month.year, month.month + 1, 0);
  final from = dateOnly(project.createdAt);
  final today = dateOnly(now);
  final target = project.targetDate;
  final to = switch (project.endedAt) {
    final ended? => dateOnly(ended),
    null => target != null && target.isAfter(today) ? target : today,
  };
  if (to.isBefore(first) || from.isAfter(last)) return null;
  return (
    project: project,
    from: from.isBefore(first) ? 1 : from.day,
    to: to.isAfter(last) ? last.day : to.day,
  );
}

/// How a month is written in an address and in a record: 2027-01.
String monthKey(DateTime month) => dayToRecord(month).substring(0, 7);

/// The month in an address, or null when it is not one.
DateTime? monthFromKey(String key) {
  if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(key)) return null;
  return dayFromRecord('$key-01');
}

/// The first year there is anything to look back on.
int firstYear({
  required List<Goal> goals,
  required List<Effort> efforts,
  required List<DoneEntry> history,
  required DateTime now,
}) => [
  for (final goal in goals) goal.createdAt.year,
  for (final effort in efforts) effort.createdAt.year,
  for (final entry in history) entry.at.year,
].fold(now.year, (first, year) => year < first ? year : first);

/// What is wrong with a theme, or null when it is fine.
String? themeProblem(String value) {
  final length = value.trim().length;
  return length > maxThemeLength
      ? 'That is $length characters. Shorten it to $maxThemeLength.'
      : null;
}

abstract interface class ThemeRepository {
  /// Every month's theme, by [monthKey].
  Future<Map<String, String>> all();

  /// Saves a month's theme. An empty one takes it away.
  Future<void> save(DateTime month, String theme);
}
