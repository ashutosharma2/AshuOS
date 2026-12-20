import '../../../shared/utils/dates.dart';
import '../../efforts/domain/effort.dart';
import '../../goals/domain/goal.dart';
import '../../habits/domain/habit.dart';
import '../../history/domain/done_entry.dart';
import '../../tasks/domain/duration_text.dart';
import '../../tasks/domain/task.dart';
import '../../tasks/domain/task_lists.dart';

/// How many things make a full day. Suggestions fill up to this and stop, so
/// finishing early never brings more work.
const fullDay = 3;

/// The key that turns down every suggestion of a day, once the rest of it has
/// been moved to tomorrow.
const wholeDay = 'day';

/// A goal with nothing finished for this many days counts as quiet.
const quietAfter = 7;

/// A target date this many days away, or closer, counts as soon.
const dueSoon = 14;

/// Something that could be done today, and why. It is only a suggestion:
/// nothing changes until the person accepts it.
sealed class Suggestion {
  const Suggestion({required this.reason});

  final String reason;

  /// The same for the same suggestion, so a skip is remembered.
  String get key;
  String get title;
  String? get goalId;
}

/// Do this task today.
class TaskSuggestion extends Suggestion {
  const TaskSuggestion(this.task, {required super.reason});

  final Task task;

  @override
  String get key => 'task-${task.id}';
  @override
  String get title => task.title;
  @override
  String? get goalId => task.goalId;
}

/// This goal has nothing to do next, so think of one small step.
class StepSuggestion extends Suggestion {
  const StepSuggestion(this.goal, {required super.reason});

  final Goal goal;

  @override
  String get key => 'step-${goal.id}';
  @override
  String get title => goal.title;
  @override
  String? get goalId => goal.id;
}

/// What today looks like: what is already planned, and what is suggested.
class DayPlan {
  DayPlan({
    required List<Task> tasks,
    required List<Goal> goals,
    required List<Effort> efforts,
    required List<Habit> habits,
    required List<DoneEntry> history,
    required Set<String> skipped,
    required DateTime now,
  }) : _day = dateOnly(now),
       today = TodayTasks(tasks, now),
       nextMilestones = [
         for (final goal in goals)
           if (!goal.isDone)
             if (goal.next case final next?) (goal, next),
       ],
       hasNothing = tasks.isEmpty && goals.isEmpty && habits.isEmpty {
    final running = _runningHabits(habits, efforts, goals);
    routines = [
      for (final habit in running)
        if (habit.isForDay(_day)) habit,
    ];
    suggestions = _suggest(
      today,
      routines,
      _goalsWithRoutine(running, efforts),
      tasks,
      goals,
      efforts,
      history,
      skipped,
      _day,
    );
    final suggested = {for (final suggestion in suggestions) suggestion.key};
    anyDay = [
      for (final task in today.anyDay)
        if (!suggested.contains('task-${task.id}')) task,
    ];
  }

  final DateTime _day;
  final TodayTasks today;

  /// The habits that belong to today, done or not.
  late final List<Habit> routines;
  late final List<Suggestion> suggestions;

  /// Tasks without a day that are not among the suggestions.
  late final List<Task> anyDay;

  /// Each open goal's next milestone.
  final List<(Goal, Milestone)> nextMilestones;

  /// Whether there is nothing in the app to plan with yet.
  final bool hasNothing;

  /// What is still to do today, in order: tasks, then routines.
  List<String> get open => [
    for (final task in today.open) task.title,
    for (final habit in routines)
      if (!habit.isDoneOn(_day)) habit.title,
  ];

  int get _total => today.total + routines.length;

  /// The day in two short lines.
  ({String title, String detail}) get brief {
    if (open.firstOrNull case final next?) {
      return (title: 'Start with “$next”', detail: _progress);
    }
    if (_total > 0) {
      return (
        title: 'That is everything for today',
        detail: _total == 1 ? 'Done.' : 'All $_total done.',
      );
    }
    return suggestions.isEmpty
        ? (
            title: 'Nothing is planned for today',
            detail: 'Enjoy the space, or add something.',
          )
        : (
            title: 'Nothing is planned for today yet',
            detail: suggestions.length == 1
                ? 'This would help the most. You decide.'
                : 'These would help the most. You decide.',
          );
  }

  String get _progress {
    final waiting = routines.where((habit) => !habit.isDoneOn(_day));
    final left = waiting.fold(
      today.minutesLeft,
      (total, habit) => total + (habit.minutes ?? 0),
    );
    final someUnknown =
        today.someUnknown || waiting.any((habit) => habit.minutes == null);
    final done = _total - open.length;
    final about = someUnknown ? 'at least' : 'about';
    if (done == 0) {
      final count = _total == 1 ? '1 thing today' : '$_total things today';
      return left == 0 ? '$count.' : '$count, $about ${durationText(left)}.';
    }
    final progress = '$done of $_total done.';
    return left == 0
        ? progress
        : '$progress ${about[0].toUpperCase()}${about.substring(1)} '
              '${durationText(left)} left.';
  }
}

/// Habits that are still going. A stopped system's habits rest with it, and so
/// do those of a finished goal.
List<Habit> _runningHabits(
  List<Habit> habits,
  List<Effort> efforts,
  List<Goal> goals,
) {
  final resting = {
    for (final effort in efforts)
      if (!effort.isOpen ||
          goals.any((goal) => goal.id == effort.goalId && goal.isDone))
        effort.id,
  };
  return [
    for (final habit in habits)
      if (!resting.contains(habit.effortId)) habit,
  ];
}

/// The goals these habits work towards, through their systems.
Map<String, Set<String>> _goalsWithRoutine(
  List<Habit> habits,
  List<Effort> efforts,
) {
  final goalOf = {for (final effort in efforts) effort.id: effort.goalId};
  return {
    for (final habit in habits) habit.id: {?goalOf[habit.effortId]},
  };
}

/// How strongly something is suggested, the strongest first (ADR-008).
enum _Rank { markedFirst, dueSoon, quietGoal, nextForGoal, onTheList }

typedef _Candidate = ({
  Suggestion suggestion,
  _Rank rank,

  /// Orders candidates of the same rank, the smallest first.
  int weight,
  DateTime since,
});

List<Suggestion> _suggest(
  TodayTasks today,
  List<Habit> routines,
  Map<String, Set<String>> goalsOfHabit,
  List<Task> tasks,
  List<Goal> goals,
  List<Effort> efforts,
  List<DoneEntry> history,
  Set<String> skipped,
  DateTime date,
) {
  final planned = [...today.planned];
  final room =
      fullDay -
      planned.length -
      routines.length -
      today.anyDay.where((t) => t.isDone).length;
  if (room <= 0 || skipped.contains(wholeDay)) return const [];

  final goalById = {for (final goal in goals) goal.id: goal};
  final effortById = {for (final effort in efforts) effort.id: effort};
  final quiet = {
    for (final goal in goals)
      if (!goal.isDone)
        if (_daysQuiet(goal, history, date) case final days
            when days >= quietAfter)
          goal.id: days,
  };

  final candidates = <_Candidate>[
    for (final task in tasks)
      if (!task.isDone && task.day == null)
        if (effortById[task.effortId]?.isOpen ?? true)
          if (!(goalById[task.goalId]?.isDone ?? false))
            _forTask(
              task,
              goalById[task.goalId],
              effortById[task.effortId],
              quiet[task.goalId],
              date,
            ),
    for (final goal in goals)
      if (_needsStep(goal, tasks) &&
          !goalsOfHabit.values.any((goals) => goals.contains(goal.id)))
        _forStep(goal, quiet[goal.id]),
  ]..removeWhere((c) => skipped.contains(c.suggestion.key));
  candidates.sort(_compare);

  final chosen = <_Candidate>[];
  final goalsInPlay = {
    for (final task in planned) ?task.goalId,
    for (final habit in routines) ...?goalsOfHabit[habit.id],
  };
  bool isStep(_Candidate c) => c.suggestion is StepSuggestion;

  // Best first, but a goal only gets a second place once the others had one,
  // and one new step to think of is enough for a day.
  for (final oneEach in [true, false]) {
    for (final candidate in candidates) {
      if (chosen.length == room) break;
      if (chosen.contains(candidate)) continue;
      if (isStep(candidate) && chosen.any(isStep)) continue;
      final goalId = candidate.suggestion.goalId;
      if (oneEach && goalsInPlay.contains(goalId)) continue;
      chosen.add(candidate);
      if (goalId != null) goalsInPlay.add(goalId);
    }
  }

  // Deadlines must not crowd out everything else: the last place goes to a
  // quiet goal, unless one is already in today's plan.
  if (chosen.length == room && !goalsInPlay.any(quiet.containsKey)) {
    final neglected = candidates
        .where((c) => quiet.containsKey(c.suggestion.goalId))
        .where((c) => !isStep(c) || !chosen.take(room - 1).any(isStep))
        .firstOrNull;
    if (neglected != null) chosen.last = neglected;
  }
  return [for (final candidate in chosen) candidate.suggestion];
}

int _daysQuiet(Goal goal, List<DoneEntry> history, DateTime date) {
  var last = goal.createdAt;
  for (final entry in history) {
    if (entry.goalId == goal.id && entry.at.isAfter(last)) last = entry.at;
  }
  return daysBetween(last, date);
}

/// An open goal with nothing left to do, unless every milestone is reached.
bool _needsStep(Goal goal, List<Task> tasks) =>
    !goal.isDone &&
    !(goal.milestones.isNotEmpty && goal.next == null) &&
    !tasks.any((task) => task.goalId == goal.id && !task.isDone);

_Candidate _forTask(
  Task task,
  Goal? goal,
  Effort? effort,
  int? daysQuiet,
  DateTime date,
) {
  _Candidate found(_Rank rank, int weight, String reason) => (
    suggestion: TaskSuggestion(task, reason: reason),
    rank: rank,
    weight: weight,
    since: task.createdAt,
  );

  if (task.isPriority) {
    return found(_Rank.markedFirst, 0, 'You marked this to do first.');
  }
  final due = [
    if (effort?.targetDate case final day?) (effort!.title, day),
    if (goal?.targetDate case final day?) (goal!.title, day),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  if (due.firstOrNull case (final title, final day)) {
    final days = daysBetween(date, day);
    if (days <= dueSoon) {
      return found(_Rank.dueSoon, days, '“$title” ${_dueText(days)}.');
    }
  }
  if (daysQuiet != null) {
    return found(
      _Rank.quietGoal,
      -daysQuiet,
      '“${goal!.title}” has been quiet for $daysQuiet days.',
    );
  }
  if (goal != null) {
    return found(_Rank.nextForGoal, 0, 'Next for “${goal.title}”.');
  }
  return found(_Rank.onTheList, 0, 'On your list for any day.');
}

_Candidate _forStep(Goal goal, int? daysQuiet) => (
  suggestion: StepSuggestion(
    goal,
    reason: daysQuiet == null
        ? 'This goal has nothing to do next.'
        : 'Quiet for $daysQuiet days, with nothing to do next.',
  ),
  rank: daysQuiet == null ? _Rank.nextForGoal : _Rank.quietGoal,
  weight: daysQuiet == null ? 0 : -daysQuiet,
  since: goal.createdAt,
);

String _dueText(int days) => switch (days) {
  < -1 => 'was due ${-days} days ago',
  -1 => 'was due yesterday',
  0 => 'is due today',
  1 => 'is due tomorrow',
  _ => 'is due in $days days',
};

/// The same order every time, whatever order things were saved in.
int _compare(_Candidate a, _Candidate b) {
  for (final difference in [
    a.rank.index - b.rank.index,
    a.weight - b.weight,
    a.since.compareTo(b.since),
  ]) {
    if (difference != 0) return difference;
  }
  return a.suggestion.key.compareTo(b.suggestion.key);
}

/// Which suggestions were turned down, and on which day.
abstract interface class SkipRepository {
  Future<Set<String>> skippedOn(DateTime day);

  /// Remembers the skip for that day only. Earlier days are forgotten.
  Future<void> skip(DateTime day, String key);

  /// Takes a skip of that day back.
  Future<void> unskip(DateTime day, String key);
}
