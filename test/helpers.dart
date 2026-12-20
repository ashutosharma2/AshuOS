import 'dart:convert';
import 'dart:io';

import 'package:ashuos/app.dart';
import 'package:ashuos/core/router/app_router.dart';
import 'package:ashuos/core/storage/app_database.dart';
import 'package:ashuos/core/theme/app_theme.dart';
import 'package:ashuos/core/utils/clock.dart';
import 'package:ashuos/features/efforts/data/effort_record.dart';
import 'package:ashuos/features/efforts/domain/effort.dart';
import 'package:ashuos/features/goals/data/goal_record.dart';
import 'package:ashuos/features/goals/domain/goal.dart';
import 'package:ashuos/features/habits/data/habit_record.dart';
import 'package:ashuos/features/habits/domain/habit.dart';
import 'package:ashuos/features/history/data/history_store.dart';
import 'package:ashuos/features/numbers/data/measure_record.dart';
import 'package:ashuos/features/numbers/domain/measure.dart';
import 'package:ashuos/features/planner/domain/goal_plan.dart';
import 'package:ashuos/features/planner/presentation/planner_providers.dart';
import 'package:ashuos/features/tasks/data/task_record.dart';
import 'package:ashuos/features/tasks/domain/task.dart';
import 'package:ashuos/features/vision/data/vision_record.dart';
import 'package:ashuos/features/vision/domain/vision_item.dart';
import 'package:ashuos/features/vision/presentation/vision_providers.dart';
import 'package:ashuos/features/wake_up/domain/wake_up.dart';
import 'package:ashuos/features/wake_up/presentation/wake_up_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast_memory.dart' hide Finder;

import 'fixtures.dart';

/// Stands in for the device's notifications, and remembers what it was told.
class FakeAlerts implements DeviceAlerts {
  FakeAlerts({this.isSupported = true, this.allowed = true});

  @override
  bool isSupported;
  bool allowed;

  /// What the person answers when asked.
  bool answer = true;
  bool broken = false;

  int timesAsked = 0;
  int timesPrepared = 0;
  int timesOpenedSettings = 0;
  List<WakeUpMessage> prepared = [];
  List<WakeUpMessage> triedOut = [];

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<bool> askPermission() async {
    timesAsked++;
    return allowed = answer;
  }

  @override
  Future<void> openSettings() async => timesOpenedSettings++;

  @override
  Future<void> prepare(List<WakeUpMessage> messages) async {
    if (broken) throw StateError('no room');
    timesPrepared++;
    prepared = messages;
  }

  @override
  Future<void> tryOut(WakeUpMessage message) async => triedOut.add(message);
}

/// Stands in for the Keychain.
class FakeVault implements KeyVault {
  FakeVault({this.key, this.isSupported = true});

  String? key;

  @override
  bool isSupported;

  @override
  Future<String?> read() async => key;

  @override
  Future<void> save(String key) async => this.key = key;

  @override
  Future<void> remove() async => key = null;
}

/// Stands in for the AI, and counts how often it is asked.
class FakePlanner implements GoalPlanner {
  FakePlanner([this.answer]);

  Future<GoalPlan> Function(Goal goal)? answer;
  final asked = <Goal>[];

  @override
  Future<GoalPlan> planFor(Goal goal) {
    asked.add(goal);
    return answer?.call(goal) ?? (throw StateError('not expected'));
  }
}

/// Keeps photos only as long as the test.
class FakePhotos implements PhotoStore {
  final saved = <String, Uint8List>{};

  @override
  Future<void> save(String id, Uint8List bytes) async => saved[id] = bytes;

  @override
  Future<Uint8List?> read(String id) async => saved[id];

  @override
  Future<void> delete(String id) async => saved.remove(id);
}

/// Stands in for the photo library.
class FakePhotoPicker implements PhotoPicker {
  FakePhotoPicker([this.answer]);

  Future<PickedPhoto?> Function()? answer;

  @override
  Future<PickedPhoto?> pick() async => answer?.call();
}

/// The smallest PNG there is.
final tinyPhoto = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
  'WjR9awAAAABJRU5ErkJggg==',
);

/// A database that lives only as long as the test.
Future<Database> memoryDatabase({
  List<Goal> goals = const [],
  List<Task> tasks = const [],
  List<Effort> efforts = const [],
  List<Habit> habits = const [],
  List<VisionItem> vision = const [],
  List<Measure> numbers = const [],
}) async {
  // Its pauses never end while a test holds the clock still.
  disableSembastCooperator();
  final database = await newDatabaseFactoryMemory().openDatabase('test');
  for (final goal in goals) {
    await Stores.goals.record(goal.id).put(database, goalToRecord(goal));
  }
  for (final task in tasks) {
    await Stores.tasks.record(task.id).put(database, taskToRecord(task));
  }
  for (final effort in efforts) {
    await Stores.efforts
        .record(effort.id)
        .put(database, effortToRecord(effort));
  }
  for (final habit in habits) {
    await Stores.habits.record(habit.id).put(database, habitToRecord(habit));
  }
  for (final item in vision) {
    await Stores.vision.record(item.id).put(database, visionToRecord(item));
  }
  for (final measure in numbers) {
    await Stores.numbers
        .record(measure.id)
        .put(database, measureToRecord(measure));
  }
  // Opening the real database does this too.
  await fillHistory(database);
  return database;
}

/// Loads the real Inter file, so tests measure the font the app ships.
Future<void> loadInter() async {
  final bytes = File('assets/fonts/Inter.ttf').readAsBytesSync();
  final loader = FontLoader('Inter')
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
}

/// Starts the whole app at a given window size, with the invented goals,
/// tasks, projects and systems saved unless another [database] is given.
Future<Database> pumpApp(
  WidgetTester tester, {
  required Size size,
  double textScale = 1,
  Database? database,
  Future<Database> Function()? openDatabase,
  DateTime Function()? clock,
  FakeAlerts? alerts,
  FakeVault? vault,
  FakePlanner? planner,
  FakePhotos? photos,
  FakePhotoPicker? picker,
  List<Override> overrides = const [],
}) async {
  final saved =
      database ??
      await memoryDatabase(
        goals: testGoals,
        tasks: testTasks,
        efforts: testEfforts,
      );
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...overrides,
        databaseProvider.overrideWith((ref) => openDatabase?.call() ?? saved),
        clockProvider.overrideWithValue(clock ?? () => testNow),
        deviceAlertsProvider.overrideWithValue(alerts ?? FakeAlerts()),
        keyVaultProvider.overrideWithValue(vault ?? FakeVault()),
        goalPlannerProvider.overrideWithValue(planner ?? FakePlanner()),
        photoStoreProvider.overrideWith((_) => photos ?? FakePhotos()),
        photoPickerProvider.overrideWithValue(picker ?? FakePhotoPicker()),
      ],
      child: const AshuApp(),
    ),
  );
  await tester.pumpAndSettle();
  return saved;
}

/// Starts the whole app and draws one frame, for content that never arrives.
Future<void> pumpAppOnce(
  WidgetTester tester, {
  required List<Override> overrides,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...overrides,
        clockProvider.overrideWithValue(() => testNow),
        deviceAlertsProvider.overrideWithValue(FakeAlerts()),
        keyVaultProvider.overrideWithValue(FakeVault()),
      ],
      child: const AshuApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

/// Shows one widget in the app's theme.
Future<void> pumpPart(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(body: Center(child: child)),
  ),
);

/// A phone tall enough to show a whole screen at once.
const tall = Size(393, 1800);

/// The round mark that ticks this task or milestone.
Finder tick(String title) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      widget.properties.checked != null &&
      widget.properties.label == title,
);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens the screen at this address.
Future<void> go(WidgetTester tester, String path) async {
  ProviderScope.containerOf(tester.element(find.byType(AshuApp)))
      .read(routerProvider)
      .go(path);
  await tester.pumpAndSettle();
}

/// Closes the app and starts it again on the same saved data.
Future<void> restart(WidgetTester tester, Database database) async {
  await tester.pumpWidget(const SizedBox());
  await pumpApp(tester, size: tall, database: database);
}

/// The text field with this label.
Finder field(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is Semantics && widget.properties.label == label,
  ),
  matching: find.byType(TextField),
);

/// The list to choose from with this label.
Finder dropdown(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is Semantics && widget.properties.label == label,
  ),
  matching: find.byWidgetPredicate(
    (widget) => widget is DropdownButtonFormField,
  ),
);

Future<void> choose(WidgetTester tester, String label, String option) async {
  await tap(tester, dropdown(label));
  await tap(tester, find.text(option).last);
}
