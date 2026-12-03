import '../../../shared/models/life_area.dart';

/// Something to do today.
class DayTask {
  const DayTask({
    required this.id,
    required this.title,
    required this.area,
    required this.minutes,
    this.isPriority = false,
    this.isDone = false,
  });

  final String id;
  final String title;
  final LifeArea area;
  final int minutes;
  final bool isPriority;
  final bool isDone;

  DayTask copyWith({bool? isDone}) => DayTask(
    id: id,
    title: title,
    area: area,
    minutes: minutes,
    isPriority: isPriority,
    isDone: isDone ?? this.isDone,
  );
}

/// A block of time in the day.
class ScheduleBlock {
  const ScheduleBlock({
    required this.title,
    required this.start,
    required this.end,
  });

  final String title;
  final DateTime start;
  final DateTime end;
}

/// Everything Home shows for one day.
class DayPlan {
  const DayPlan({
    required this.focus,
    required this.tasks,
    required this.schedule,
  });

  final String focus;
  final List<DayTask> tasks;
  final List<ScheduleBlock> schedule;

  bool get isEmpty => tasks.isEmpty && schedule.isEmpty;

  List<DayTask> get priorities => [
    for (final task in tasks)
      if (task.isPriority) task,
  ];

  List<DayTask> get others => [
    for (final task in tasks)
      if (!task.isPriority) task,
  ];

  int get doneCount => tasks.where((task) => task.isDone).length;

  /// Minutes of work still to do.
  int get minutesLeft => tasks
      .where((task) => !task.isDone)
      .fold(0, (total, task) => total + task.minutes);

  DayPlan withTaskToggled(String id) => DayPlan(
    focus: focus,
    schedule: schedule,
    tasks: [
      for (final task in tasks)
        task.id == id ? task.copyWith(isDone: !task.isDone) : task,
    ],
  );
}

abstract interface class DayRepository {
  Future<DayPlan> planFor(DateTime day);
}
