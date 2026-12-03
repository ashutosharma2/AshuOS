import 'package:ashuos/app.dart';
import 'package:ashuos/core/router/app_router.dart';
import 'package:ashuos/core/router/destinations.dart';
import 'package:ashuos/core/theme/app_spacing.dart';
import 'package:ashuos/features/goals/data/local_goal_repository.dart';
import 'package:ashuos/features/goals/domain/goal.dart';
import 'package:ashuos/features/tasks/data/local_task_repository.dart';
import 'package:ashuos/features/tasks/domain/task.dart';
import 'package:ashuos/features/tasks/presentation/task_providers.dart';
import 'package:ashuos/shared/models/life_area.dart';
import 'package:ashuos/shared/widgets/check_mark.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast.dart' show Database;

import '../fixtures.dart';
import '../helpers.dart';

const tall = Size(393, 1800);

Finder field(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is Semantics && widget.properties.label == label,
  ),
  matching: find.byType(TextField),
);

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

Future<void> choose(WidgetTester tester, String label, String option) async {
  await tap(
    tester,
    find.descendant(
      of: find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == label,
      ),
      matching: find.byWidgetPredicate(
        (widget) => widget is DropdownButtonFormField,
      ),
    ),
  );
  await tap(tester, find.text(option).last);
}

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

Future<List<Task>> savedTasks(Database database) =>
    LocalTaskRepository(database).all();
Future<List<Goal>> savedGoals(Database database) =>
    LocalGoalRepository(database).all();

/// Reads well, but cannot save until told otherwise.
class StuckTasks implements TaskRepository {
  bool stuck = true;
  final kept = <Task>[...testTasks];

  @override
  Future<List<Task>> all() async => kept;

  @override
  Future<void> save(Task task) async {
    if (stuck) throw StateError('disk full');
  }

  @override
  Future<void> delete(String id) async {
    if (stuck) throw StateError('disk full');
  }
}

void main() {
  setUpAll(loadInter);

  testWidgets('a goal, a milestone and a task survive a restart', (
    tester,
  ) async {
    final database = await pumpApp(
      tester,
      size: tall,
      database: await memoryDatabase(),
    );
    await go(tester, Destination.goals.path);

    await tap(tester, find.text('Add goal'));
    await tester.enterText(field('Goal'), '  Learn to sail  ');
    await tester.enterText(field('Why it matters'), 'Live by the sea');
    await choose(tester, 'Area of life', 'Exploration');
    await tap(tester, find.text('Add goal').last);

    // The new goal opens by itself.
    expect(find.text('Learn to sail'), findsOneWidget);
    expect(find.text('Live by the sea'), findsOneWidget);

    await tap(tester, find.text('Add milestone'));
    await tester.enterText(field('Milestone'), 'Pass the first course');
    await tester.enterText(field('Done when'), 'Certificate in hand');
    await tap(tester, find.text('Add milestone').last);
    expect(find.text('0 of 1 milestone'), findsOneWidget);

    await tap(tester, find.text('Add task'));
    await tester.enterText(field('What needs doing'), 'Find a sailing club');
    await choose(tester, 'Milestone', 'Pass the first course');
    await choose(tester, 'How long', '30 min');
    await tap(tester, find.text('Add task').last);
    expect(find.text('Find a sailing club'), findsOneWidget);

    await restart(tester, database);
    expect(find.text('Find a sailing club'), findsOneWidget);
    expect(find.text('Pass the first course'), findsOneWidget);

    final goal = (await savedGoals(database)).single;
    final task = (await savedTasks(database)).single;
    expect(goal.title, 'Learn to sail');
    expect(goal.area, LifeArea.exploration);
    expect(task.goalId, goal.id);
    expect(task.milestoneId, goal.milestones.single.id);
    expect(task.area, LifeArea.exploration, reason: 'taken from its goal');
    expect(task.minutes, 30);
    expect(task.day, isNull);
  });

  testWidgets('ticking is saved, counted, and can be undone', (tester) async {
    final database = await pumpApp(tester, size: tall);
    expect(find.text('1 of 4 done. About 1 h 45 min left.'), findsOneWidget);

    await tap(tester, tick('Swim 1,000 m'));
    expect(find.text('2 of 4 done. About 55 min left.'), findsOneWidget);
    await restart(tester, database);
    expect(find.text('2 of 4 done. About 55 min left.'), findsOneWidget);

    await tap(tester, tick('Swim 1,000 m'));
    expect(find.text('1 of 4 done. About 1 h 45 min left.'), findsOneWidget);
    final swim = (await savedTasks(database))
        .singleWhere((t) => t.id == 'swim');
    expect(swim.isDone, isFalse);
    expect(swim.milestoneId, 'two', reason: 'ticking changes nothing else');
  });

  testWidgets('two quick ticks are both saved', (tester) async {
    final database = await pumpApp(tester, size: tall);
    await tester.tap(tick('Swim 1,000 m'));
    await tester.tap(tick('Write the essay introduction'));
    await tester.pumpAndSettle();
    expect(find.text('3 of 4 done. About 10 min left.'), findsOneWidget);
    expect(
      (await savedTasks(database)).where((t) => t.isDoneOn(testToday)),
      hasLength(3),
    );
  });

  testWidgets('finishing tasks never moves a goal’s progress', (tester) async {
    final database = await pumpApp(tester, size: tall);
    await go(tester, AppRoutes.goal('swim'));
    expect(find.text('50%'), findsOneWidget);
    await tap(tester, tick('Swim 1,000 m'));
    expect(find.text('50%'), findsOneWidget);

    await tap(tester, tick('Swim 2 km'));
    expect(find.text('100%'), findsOneWidget);
    expect((await savedGoals(database))[1].doneCount, 2);
    // Reaching every milestone does not finish the goal. You do.
    expect(find.text('Mark goal as finished'), findsOneWidget);
  });

  testWidgets('a goal can be finished and opened again', (tester) async {
    final database = await pumpApp(tester, size: tall);
    await go(tester, AppRoutes.goal('swim'));
    await tap(tester, find.text('Mark goal as finished'));
    expect(find.text('Finished Dec 3, 2026'), findsOneWidget);
    await go(tester, Destination.goals.path);
    expect(find.text('Finished'), findsOneWidget);
    await go(tester, Destination.home.path);
    expect(find.text('Swim 2 km'), findsNothing, reason: 'nothing is next');

    await go(tester, AppRoutes.goal('swim'));
    await tap(tester, find.text('Open goal again'));
    expect((await savedGoals(database))[1].isDone, isFalse);
  });

  testWidgets('a task can be edited', (tester) async {
    final database = await pumpApp(tester, size: tall);
    await tap(tester, find.text('Call the library'));
    expect(find.text('Edit task'), findsOneWidget);
    await tester.enterText(field('What needs doing'), 'Email the library');
    await choose(tester, 'Goal', 'Read 12 geopolitics books');
    await tap(tester, find.text('Do this first'));
    await tap(tester, find.text('Save'));

    expect(find.text('Email the library'), findsOneWidget);
    final task = (await savedTasks(database))
        .singleWhere((t) => t.id == 'call');
    expect(task.goalId, 'read');
    expect(task.area, LifeArea.intellect);
    expect(task.isPriority, isTrue);
    expect(task.createdAt, testTasks[4].createdAt);
  });

  testWidgets('choosing another goal forgets the old milestone', (
    tester,
  ) async {
    final database = await pumpApp(tester, size: tall);
    await tap(tester, find.text('Swim 1,000 m'));
    await choose(tester, 'Goal', 'Read 12 geopolitics books');
    await tap(tester, find.text('Save'));
    final swim = (await savedTasks(database))
        .singleWhere((t) => t.id == 'swim');
    expect(swim.goalId, 'read');
    expect(swim.milestoneId, isNull);
  });

  testWidgets('a day can be chosen and cleared', (tester) async {
    final database = await pumpApp(tester, size: tall);
    await tap(tester, find.text('Add task').first);
    await tester.enterText(field('What needs doing'), 'Post the letter');
    expect(find.text('Dec 3, 2026'), findsOneWidget, reason: 'from Home');
    await tap(tester, find.text('Dec 3, 2026'));
    await tap(tester, find.text('18'));
    await tap(tester, find.text('OK'));
    expect(find.text('Dec 18, 2026'), findsOneWidget);
    await tap(tester, find.byTooltip('Clear Day'));
    expect(find.text('Any day'), findsWidgets);
    await tap(tester, find.text('Add task').last);
    expect((await savedTasks(database)).last.day, isNull);
  });

  testWidgets('a task with no name is not saved, and says why', (tester) async {
    final database = await pumpApp(tester, size: tall);
    await tap(tester, find.text('Add task').first);
    await tester.enterText(field('What needs doing'), '   ');
    await tap(tester, find.text('Add task').last);
    expect(find.text('Give it a name.'), findsOneWidget);
    expect(await savedTasks(database), hasLength(testTasks.length));

    await tap(tester, find.text('Cancel'));
    expect(find.text('New task'), findsNothing);
  });

  testWidgets('a goal needs a name and an area', (tester) async {
    final database = await pumpApp(tester, size: tall);
    await go(tester, Destination.goals.path);
    await tap(tester, find.text('Add goal'));
    await tap(tester, find.text('Add goal').last);
    expect(find.text('Give it a name.'), findsOneWidget);
    expect(find.text('Choose an area of life.'), findsOneWidget);
    expect(await savedGoals(database), hasLength(testGoals.length));
  });

  testWidgets('deleting a task asks first', (tester) async {
    final database = await pumpApp(tester, size: tall);
    Future<bool> there() async =>
        (await savedTasks(database)).any((t) => t.id == 'call');

    await tap(tester, find.text('Call the library'));
    await tap(tester, find.text('Delete task'));
    await tap(tester, find.text('Cancel').last);
    expect(await there(), isTrue);

    await tap(tester, find.text('Delete task'));
    await tap(tester, find.text('Delete'));
    expect(await there(), isFalse);
    expect(find.text('Call the library'), findsNothing);
  });

  testWidgets('deleting a goal says its tasks stay, and they do', (
    tester,
  ) async {
    final database = await pumpApp(tester, size: tall);
    await go(tester, AppRoutes.goal('read'));
    await tap(tester, find.text('Edit goal'));
    await tap(tester, find.text('Delete goal'));
    expect(
      find.textContaining('Its 2 tasks stay, without a goal.'),
      findsOneWidget,
    );
    await tap(tester, find.text('Delete'));

    // Back on the list of goals, which no longer has it.
    expect(find.text('Swim 2 km without stopping'), findsOneWidget);
    expect(find.text('Read 12 geopolitics books'), findsNothing);
    expect(await savedTasks(database), hasLength(testTasks.length));
    await go(tester, Destination.home.path);
    expect(find.text('Read one chapter on trade routes'), findsOneWidget);
    expect(find.text('Read 12 geopolitics books'), findsNothing);
  });

  testWidgets('deleting a milestone leaves its tasks with the goal', (
    tester,
  ) async {
    final database = await pumpApp(tester, size: tall);
    await go(tester, AppRoutes.goal('swim'));
    await tap(tester, find.text('Swim 2 km').first);
    await tap(tester, find.text('Delete milestone'));
    await tap(tester, find.text('Delete'));
    expect(find.text('1 of 1 milestone'), findsOneWidget);
    final swim = (await savedTasks(database))
        .singleWhere((t) => t.id == 'swim');
    expect(swim.goalId, 'swim');
    expect(swim.milestoneId, isNull);
  });

  testWidgets('editing a finished milestone keeps it finished', (tester) async {
    final database = await pumpApp(tester, size: tall);
    await go(tester, AppRoutes.goal('swim'));
    await tap(tester, find.text('Swim 1 km'));
    await tester.enterText(field('Milestone'), 'Swim one kilometre');
    await tap(tester, find.text('Save'));
    final milestone = (await savedGoals(database))[1].milestones.first;
    expect(milestone.title, 'Swim one kilometre');
    expect(milestone.completedAt, DateTime(2026, 11, 25, 8));
  });

  testWidgets('all tasks can be filtered', (tester) async {
    await pumpApp(tester, size: tall);
    await tap(tester, find.text('All tasks'));
    expect(find.text('Try on walking boots'), findsOneWidget);
    expect(find.text('Planned for Dec 1, 2026'), findsOneWidget);
    expect(find.text('Write up last month’s notes'), findsNothing);

    await tap(tester, find.widgetWithText(InkWell, 'Physical').first);
    expect(find.text('Swim 1,000 m'), findsOneWidget);
    expect(find.text('Try on walking boots'), findsNothing);
    await tap(tester, find.text('Done'));
    expect(find.text('Nothing done yet'), findsOneWidget);
    await tap(tester, find.widgetWithText(InkWell, 'Physical').first);
    expect(find.text('Done Nov 28, 2026'), findsOneWidget);
  });

  testWidgets('a tick that cannot be saved is not shown as done', (
    tester,
  ) async {
    final stuck = StuckTasks();
    await pumpApp(
      tester,
      size: tall,
      overrides: [taskRepositoryProvider.overrideWith((ref) => stuck)],
    );
    await tap(tester, tick('Swim 1,000 m'));
    expect(find.text('Could not save that. Try again.'), findsOneWidget);
    expect(find.text('1 of 4 done. About 1 h 45 min left.'), findsOneWidget);

    stuck.stuck = false;
    await tap(tester, tick('Swim 1,000 m'));
    expect(find.text('2 of 4 done. About 55 min left.'), findsOneWidget);
  });

  testWidgets('a form that cannot be saved keeps what was typed', (
    tester,
  ) async {
    final stuck = StuckTasks();
    await pumpApp(
      tester,
      size: tall,
      overrides: [taskRepositoryProvider.overrideWith((ref) => stuck)],
    );
    await tap(tester, find.text('Add task').first);
    await tester.enterText(field('What needs doing'), 'Post the letter');
    await tap(tester, find.text('Add task').last);
    expect(find.text('Could not save that. Try again.'), findsOneWidget);
    expect(find.text('Post the letter'), findsOneWidget);

    stuck.stuck = false;
    await tap(tester, find.text('Add task').last);
    expect(find.text('New task'), findsNothing);
    expect(find.text('Post the letter'), findsOneWidget);
  });

  testWidgets('a stray tap outside a form keeps it open', (tester) async {
    await pumpApp(tester, size: tall);
    await tap(tester, find.text('Add task').first);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text('New task'), findsOneWidget);
  });

  testWidgets('an open form covers the navigation', (tester) async {
    await pumpApp(tester, size: const Size(393, 852));
    await tap(tester, find.text('Add task').first);
    await tester.tap(
      find.byKey(const ValueKey('nav-goals')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(find.text('New task'), findsOneWidget);
    expect(find.text('Good evening'), findsOneWidget);
  });

  testWidgets('screen readers hear a task, whether it is done, and how to '
      'open it', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, size: tall);
    expect(
      tester.getSemantics(tick('Swim 1,000 m')),
      isSemantics(hasCheckedState: true, isChecked: false, hasTapAction: true),
    );
    expect(
      tester.getSemantics(
        find.bySemanticsLabel(
          'Edit Swim 1,000 m, Physical, Swim 2 km without stopping, 50 min',
        ),
      ),
      isSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('ticks are big enough to touch', (tester) async {
    await pumpApp(tester, size: const Size(320, 900));
    final size = tester.getSize(
      find
          .ancestor(
            of: find.byType(CheckMark).first,
            matching: find.byType(InkWell),
          )
          .first,
    );
    expect(size.width, greaterThanOrEqualTo(AppSizes.touchTarget));
    expect(size.height, greaterThanOrEqualTo(AppSizes.touchTarget));
  });

  for (final size in [const Size(320, 568), const Size(1440, 900)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('forms fit at ${size.width} wide, text size $scale', (
        tester,
      ) async {
        await pumpApp(tester, size: size, textScale: scale);
        await tap(tester, find.text('Add task').first);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Cancel'));
        await tap(tester, find.text('Cancel'));

        await go(tester, Destination.goals.path);
        await tap(tester, find.text('Add goal'));
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Cancel'));
        await tap(tester, find.text('Cancel'));
      });
    }
  }
}
