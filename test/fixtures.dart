import 'package:ashuos/features/efforts/domain/effort.dart';
import 'package:ashuos/features/goals/domain/goal.dart';
import 'package:ashuos/features/habits/domain/habit.dart';
import 'package:ashuos/features/numbers/domain/measure.dart';
import 'package:ashuos/features/tasks/domain/task.dart';
import 'package:ashuos/features/vision/domain/vision_item.dart';
import 'package:ashuos/shared/models/life_area.dart';

/// A Thursday evening. Every test that starts the app starts it now.
final testNow = DateTime(2026, 12, 3, 18, 30);
final testToday = DateTime(2026, 12, 3);

/// Invented goals for tests.
final testGoals = [
  Goal(
    id: 'read',
    title: 'Read 12 geopolitics books',
    why: 'Become a knowledgeable and articulate person',
    area: LifeArea.intellect,
    createdAt: DateTime(2026, 11, 1, 9),
    targetDate: DateTime(2027, 6),
    milestones: [
      Milestone(
        id: 'choose',
        title: 'Choose the twelve books',
        doneWhen: 'All twelve titles are written down',
        completedAt: DateTime(2026, 11, 2, 10),
      ),
      Milestone(
        id: 'first',
        title: 'Read the first four',
        doneWhen: 'Four books finished, one page of notes each',
        completedAt: DateTime(2026, 11, 20, 10),
      ),
      const Milestone(
        id: 'next',
        title: 'Read the next four',
        doneWhen: 'Eight books finished',
      ),
      const Milestone(id: 'last', title: 'Read the last four'),
    ],
  ),
  Goal(
    id: 'swim',
    title: 'Swim 2 km without stopping',
    why: 'Become strong and athletic',
    area: LifeArea.physical,
    createdAt: DateTime(2026, 11, 2, 9),
    milestones: [
      Milestone(
        id: 'one',
        title: 'Swim 1 km',
        completedAt: DateTime(2026, 11, 25, 8),
      ),
      const Milestone(id: 'two', title: 'Swim 2 km'),
    ],
  ),
  Goal(
    id: 'trek',
    title: 'Walk a three-day trek',
    area: LifeArea.exploration,
    createdAt: DateTime(2026, 11, 3, 9),
  ),
];

/// Invented projects and systems for tests.
final testEfforts = [
  Effort(
    id: 'blog',
    kind: EffortKind.project,
    title: 'Start a reading blog',
    note: 'Five posts online',
    area: LifeArea.intellect,
    goalId: 'read',
    targetDate: DateTime(2026, 12, 20),
    createdAt: DateTime(2026, 11, 4, 9),
  ),
  Effort(
    id: 'practice',
    kind: EffortKind.system,
    title: 'Swimming practice',
    area: LifeArea.physical,
    goalId: 'swim',
    createdAt: DateTime(2026, 11, 5, 9),
  ),
  Effort(
    id: 'shelf',
    kind: EffortKind.project,
    title: 'Build a bookshelf',
    area: LifeArea.creativity,
    createdAt: DateTime(2026, 11, 6, 9),
    endedAt: DateTime(2026, 11, 30, 16),
  ),
];

Task testTask(
  String id, {
  String? title,
  LifeArea? area,
  String? goalId,
  String? milestoneId,
  String? effortId,
  DateTime? day,
  int? minutes,
  bool isPriority = false,
  DateTime? completedAt,
  int createdMinute = 0,
}) => Task(
  id: id,
  title: title ?? 'Task $id',
  area: area,
  goalId: goalId,
  milestoneId: milestoneId,
  effortId: effortId,
  day: day,
  minutes: minutes,
  isPriority: isPriority,
  completedAt: completedAt,
  createdAt: DateTime(2026, 12, 1, 9, createdMinute),
);

/// Invented tasks for tests.
final testTasks = [
  testTask(
    'draft',
    title: 'Write the essay introduction',
    area: LifeArea.expression,
    day: testToday,
    minutes: 45,
    isPriority: true,
  ),
  testTask(
    'swim',
    title: 'Swim 1,000 m',
    area: LifeArea.physical,
    goalId: 'swim',
    milestoneId: 'two',
    day: testToday,
    minutes: 50,
    isPriority: true,
    createdMinute: 1,
  ),
  testTask(
    'chapter',
    title: 'Read one chapter on trade routes',
    area: LifeArea.intellect,
    goalId: 'read',
    milestoneId: 'next',
    day: testToday,
    minutes: 30,
    completedAt: DateTime(2026, 12, 3, 8),
    createdMinute: 2,
  ),
  testTask(
    'budget',
    title: 'Check last week’s spending',
    area: LifeArea.financial,
    day: DateTime(2026, 12),
    minutes: 10,
    createdMinute: 3,
  ),
  testTask('call', title: 'Call the library', createdMinute: 4),
  testTask(
    'boots',
    title: 'Try on walking boots',
    area: LifeArea.exploration,
    goalId: 'trek',
    day: DateTime(2026, 12, 12),
    createdMinute: 5,
  ),
  testTask(
    'notes',
    title: 'Write up last month’s notes',
    area: LifeArea.intellect,
    goalId: 'read',
    completedAt: DateTime(2026, 11, 28, 20),
    createdMinute: 6,
  ),
];

/// A habit planned for Mondays, Tuesdays, Thursdays and Saturdays unless told
/// otherwise. [testNow] is a Thursday.
Habit testHabit(
  String id, {
  String? title,
  Set<int> days = const {1, 2, 4, 6},
  String? effortId,
  int? minutes,
  List<String> steps = const [],
  String smallVersion = '',
  List<DateTime> doneOn = const [],
  int createdMinute = 0,
}) => Habit(
  id: id,
  title: title ?? 'Habit $id',
  area: LifeArea.physical,
  days: days,
  effortId: effortId,
  minutes: minutes,
  steps: steps,
  smallVersion: smallVersion,
  createdAt: DateTime(2026, 11, 1, 9, createdMinute),
  doneOn: {for (final day in doneOn) day: day.add(const Duration(hours: 12))},
);

/// Invented things for the vision board.
VisionItem testNote(
  String id, {
  String? words,
  String? goalId,
  double x = 0.5,
  double y = 0.3,
  double size = 0.4,
  double angle = 0,
  int layer = 0,
  int createdMinute = 0,
}) => VisionItem(
  id: id,
  words: words ?? 'Note $id',
  goalId: goalId,
  x: x,
  y: y,
  size: size,
  angle: angle,
  layer: layer,
  createdAt: DateTime(2026, 12, 1, 9, createdMinute),
);

VisionItem testPhoto(
  String id, {
  String words = '',
  String? goalId,
  double ratio = 1.5,
  double x = 0.5,
  double y = 0.3,
  int layer = 0,
  int createdMinute = 0,
}) => VisionItem(
  id: id,
  photoRatio: ratio,
  words: words,
  goalId: goalId,
  x: x,
  y: y,
  size: 0.4,
  layer: layer,
  createdAt: DateTime(2026, 12, 1, 9, createdMinute),
);

/// An invented number. Each value is for a day counted back from [testToday].
Measure testNumber(
  String id, {
  String? title,
  String unit = 'kg',
  String? goalId,
  double? target,
  Map<int, double> daysAgo = const {},
}) => Measure(
  id: id,
  title: title ?? 'Number $id',
  unit: unit,
  goalId: goalId,
  target: target,
  createdAt: DateTime(2026, 11, 1, 9),
  values: {
    for (final MapEntry(:key, :value) in daysAgo.entries)
      DateTime(2026, 12, 3 - key): value,
  },
);
