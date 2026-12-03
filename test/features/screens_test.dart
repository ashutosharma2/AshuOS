import 'dart:async';

import 'package:ashuos/core/router/app_router.dart';
import 'package:ashuos/core/router/destinations.dart';
import 'package:ashuos/features/goals/domain/goal.dart';
import 'package:ashuos/features/goals/presentation/goal_providers.dart';
import 'package:ashuos/features/habits/domain/habit.dart';
import 'package:ashuos/features/habits/presentation/habit_providers.dart';
import 'package:ashuos/features/home/domain/day.dart';
import 'package:ashuos/features/home/presentation/day_providers.dart';
import 'package:ashuos/features/memories/domain/memory.dart';
import 'package:ashuos/features/memories/presentation/memory_providers.dart';
import 'package:ashuos/features/profile/domain/character_stat.dart';
import 'package:ashuos/features/profile/presentation/stat_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

/// Answers every screen's question the same way, and counts the asking.
class FakeLife
    implements
        DayRepository,
        GoalRepository,
        HabitRepository,
        MemoryRepository,
        StatRepository {
  FakeLife(this.answer);

  Future<List<T>> Function<T>() answer;
  int asked = 0;

  @override
  Future<DayPlan> planFor(DateTime day) async {
    asked++;
    await answer<Object>();
    return const DayPlan(focus: '', tasks: [], schedule: []);
  }

  @override
  Future<List<Never>> all() {
    asked++;
    return answer<Never>();
  }

  List<Override> get overrides => [
    dayRepositoryProvider.overrideWithValue(this),
    goalRepositoryProvider.overrideWithValue(this),
    habitRepositoryProvider.overrideWithValue(this),
    memoryRepositoryProvider.overrideWithValue(this),
    statRepositoryProvider.overrideWithValue(this),
  ];
}

Future<List<T>> nothing<T>() async => [];
Future<List<T>> failure<T>() async => throw StateError('no');
Future<List<T>> forever<T>() => Completer<List<T>>().future;

const phone = Size(393, 852);

Future<void> open(WidgetTester tester, String path) async {
  ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
      .read(routerProvider)
      .go(path);
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

const screens = {
  Destination.home: ('today', 'Nothing planned for today'),
  Destination.goals: ('your goals', 'No goals yet'),
  Destination.habits: ('your habits', 'No habits yet'),
  Destination.memories: ('your memories', 'No memories yet'),
  Destination.profile: ('your stats', 'No activity yet'),
};

void main() {
  setUpAll(loadInter);

  for (final MapEntry(key: item, value: (what, emptyTitle))
      in screens.entries) {
    group(item.label, () {
      testWidgets('marks its content as sample', (tester) async {
        await pumpApp(tester, size: phone);
        await open(tester, item.path);
        expect(find.textContaining('Sample content.'), findsOneWidget);
      });

      testWidgets('says when there is nothing', (tester) async {
        await pumpApp(
          tester,
          size: phone,
          overrides: FakeLife(nothing).overrides,
        );
        await open(tester, item.path);
        expect(find.text(emptyTitle), findsOneWidget);
        expect(find.textContaining('Sample content.'), findsNothing);
      });

      testWidgets('shows an error, and recovers on retry', (tester) async {
        final life = FakeLife(failure);
        await pumpApp(tester, size: phone, overrides: life.overrides);
        await open(tester, item.path);
        expect(find.text('Could not load $what'), findsOneWidget);

        life.answer = nothing;
        final before = life.asked;
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();
        expect(life.asked, before + 1);
        expect(find.text(emptyTitle), findsOneWidget);
      });
    });
  }

  testWidgets('a section shows progress while it loads', (tester) async {
    tester.view.physicalSize = phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final life = FakeLife(forever);
    await pumpAppOnce(tester, overrides: life.overrides);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.bySemanticsLabel('Loading today'), findsOneWidget);
  });

  testWidgets('an empty Home leads to goals', (tester) async {
    await pumpApp(tester, size: phone, overrides: FakeLife(nothing).overrides);
    await tester.tap(find.text('Go to goals'));
    await tester.pumpAndSettle();
    expect(find.text('No goals yet'), findsOneWidget);
  });

  testWidgets('ticking a task updates the count, and unticking undoes it', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(393, 1400));
    expect(find.text('1 of 5 done. About 2 h 25 min left.'), findsOneWidget);
    await tester.tap(find.text('Swim 1,000 m'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 5 done. About 1 h 35 min left.'), findsOneWidget);
    await tester.tap(find.text('Swim 1,000 m'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 5 done. About 2 h 25 min left.'), findsOneWidget);
  });

  testWidgets('a tick stays while you visit another section', (tester) async {
    await pumpApp(tester, size: const Size(393, 1400));
    await tester.tap(find.text('Swim 1,000 m'));
    await tester.pumpAndSettle();
    await open(tester, Destination.goals.path);
    await open(tester, Destination.home.path);
    expect(find.textContaining('2 of 5 done'), findsOneWidget);
  });

  testWidgets('screen readers hear a task and whether it is done', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, size: const Size(393, 1400));
    expect(
      tester.getSemantics(
        find.bySemanticsLabel('Swim 1,000 m, Physical, 50 min'),
      ),
      isSemantics(hasCheckedState: true, isChecked: false, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('a wide Home puts the schedule beside the tasks', (tester) async {
    await pumpApp(tester, size: const Size(1440, 900));
    expect(
      tester.getTopLeft(find.text('Schedule')).dx,
      greaterThan(tester.getTopRight(find.text('Do these first')).dx),
    );
  });

  testWidgets('a goal opens, shows its milestones, and goes back', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(393, 1400));
    await open(tester, Destination.goals.path);
    await tester.tap(find.text('Read 12 geopolitics books'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 4 milestones'), findsOneWidget);
    expect(find.text('By Jun 1, 2027'), findsOneWidget);
    expect(find.text('Done when: Eight books finished'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Goals'));
    await tester.pumpAndSettle();
    expect(find.text('Swim 2 km without stopping'), findsOneWidget);
  });

  testWidgets('a goal without milestones says so', (tester) async {
    await pumpApp(tester, size: phone);
    await open(tester, AppRoutes.goal('trek'));
    expect(find.text('No milestones yet'), findsOneWidget);
  });

  testWidgets('a goal that does not exist says so', (tester) async {
    await pumpApp(tester, size: phone);
    await open(tester, AppRoutes.goal('gone/away?'));
    expect(find.text('This goal is not here'), findsOneWidget);
  });

  testWidgets('a habit can be marked today but not tomorrow', (tester) async {
    await pumpApp(tester, size: phone); // Thursday, 3 December 2026.
    await open(tester, Destination.habits.path);
    expect(find.text('3 of 6 this week'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('speak-4')));
    await tester.pumpAndSettle();
    expect(find.text('4 of 6 this week'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('speak-5')));
    await tester.pumpAndSettle();
    expect(find.text('4 of 6 this week'), findsOneWidget);
  });

  testWidgets('habit days are big enough to touch on a small phone', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(320, 900));
    await open(tester, Destination.habits.path);
    final size = tester.getSize(find.byKey(const ValueKey('read-1')));
    expect(size.height, greaterThanOrEqualTo(44));
    // Seven days share a 320-wide screen, so each is narrower than 44.
    expect(size.width, greaterThanOrEqualTo(34));
  });

  testWidgets('memories can be searched, filtered and shown again', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(393, 1400));
    await open(tester, Destination.memories.path);
    expect(find.text('Sunrise on the ridge'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'pool');
    await tester.pumpAndSettle();
    expect(find.text('Swam one kilometre'), findsOneWidget);
    expect(find.text('Sunrise on the ridge'), findsNothing);

    await tester.tap(find.text('Expression'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing matches'), findsOneWidget);

    await tester.tap(find.text('Show everything'));
    await tester.pumpAndSettle();
    expect(find.text('Sunrise on the ridge'), findsOneWidget);
    expect(find.text('First debate'), findsOneWidget);
  });

  testWidgets('profile keeps attention and level apart', (tester) async {
    await pumpApp(tester, size: const Size(393, 1800));
    await open(tester, Destination.profile.path);
    expect(find.text('Primary focus'), findsOneWidget);
    expect(find.text('Maintenance'), findsOneWidget);
    // The most attention does not mean the highest level.
    expect(find.text('25% of your attention'), findsNWidgets(2));
    expect(find.text('Level 5'), findsOneWidget);
  });
}
