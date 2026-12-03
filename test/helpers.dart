import 'dart:io';

import 'package:ashuos/app.dart';
import 'package:ashuos/core/storage/app_database.dart';
import 'package:ashuos/core/theme/app_theme.dart';
import 'package:ashuos/core/utils/clock.dart';
import 'package:ashuos/features/goals/data/goal_record.dart';
import 'package:ashuos/features/goals/domain/goal.dart';
import 'package:ashuos/features/tasks/data/task_record.dart';
import 'package:ashuos/features/tasks/domain/task.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast_memory.dart';

import 'fixtures.dart';

/// A database that lives only as long as the test.
Future<Database> memoryDatabase({
  List<Goal> goals = const [],
  List<Task> tasks = const [],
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
  return database;
}

/// Loads the real Inter file, so tests measure the font the app ships.
Future<void> loadInter() async {
  final bytes = File('assets/fonts/Inter.ttf').readAsBytesSync();
  final loader = FontLoader('Inter')
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
}

/// Starts the whole app at a given window size, with the invented goals and
/// tasks saved unless another [database] is given.
Future<Database> pumpApp(
  WidgetTester tester, {
  required Size size,
  double textScale = 1,
  Database? database,
  List<Override> overrides = const [],
}) async {
  final saved =
      database ?? await memoryDatabase(goals: testGoals, tasks: testTasks);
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
        databaseProvider.overrideWith((ref) => saved),
        clockProvider.overrideWithValue(() => testNow),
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
      overrides: [...overrides, clockProvider.overrideWithValue(() => testNow)],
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
