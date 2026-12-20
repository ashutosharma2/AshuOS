import 'package:ashuos/core/router/app_router.dart';
import 'package:ashuos/core/storage/app_database.dart';
import 'package:ashuos/features/efforts/domain/effort.dart';
import 'package:ashuos/features/goals/domain/goal.dart';
import 'package:ashuos/features/history/domain/done_entry.dart';
import 'package:ashuos/features/year/domain/month_view.dart';
import 'package:ashuos/features/year/presentation/month_row.dart';
import 'package:ashuos/shared/models/life_area.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast.dart' hide Finder;

import '../fixtures.dart';
import '../helpers.dart';

Effort project(
  String id, {
  required DateTime from,
  DateTime? target,
  DateTime? ended,
  EffortKind kind = EffortKind.project,
}) => Effort(
  id: id,
  kind: kind,
  title: 'Project $id',
  area: LifeArea.career,
  createdAt: from,
  targetDate: target,
  endedAt: ended,
);

DoneEntry doneAt(DateTime at) =>
    DoneEntry(kind: DoneKind.task, id: '$at', title: 'A task', at: at);

MonthView viewOf(
  DateTime month, {
  List<Goal> goals = const [],
  List<Effort> efforts = const [],
  List<DoneEntry> history = const [],
  Map<String, String> themes = const {},
}) => MonthView(
  month,
  goals: goals,
  efforts: efforts,
  history: history,
  themes: themes,
  now: testNow,
);

void main() {
  group('a month', () {
    final november = DateTime(2026, 11);
    final december = DateTime(2026, 12);
    final january = DateTime(2027);

    (int, int)? daysOf(Effort effort, DateTime month) {
      final spans = viewOf(month, efforts: [effort]).projects;
      return spans.isEmpty ? null : (spans.single.from, spans.single.to);
    }

    test('a project runs from when it was added to its target date', () {
      final site = project(
        'site',
        from: DateTime(2026, 11, 20, 23, 30),
        target: DateTime(2027, 1, 10),
      );
      expect(daysOf(site, DateTime(2026, 10)), null);
      expect(daysOf(site, november), (20, 30));
      expect(daysOf(site, december), (1, 31));
      expect(daysOf(site, january), (1, 10));
      expect(daysOf(site, DateTime(2027, 2)), null);
    });

    test('an open project without a date, or past it, runs until today', () {
      final open = project('a', from: DateTime(2026, 11, 2));
      expect(daysOf(open, december), (1, 3));
      expect(daysOf(open, january), null);
      final late = project(
        'b',
        from: DateTime(2026, 11, 2),
        target: DateTime(2026, 11, 9),
      );
      expect(daysOf(late, november), (2, 30));
      expect(daysOf(late, december), (1, 3));
    });

    test('a finished project stops on the day it ended', () {
      final ended = project(
        'a',
        from: DateTime(2026, 11, 2),
        target: DateTime(2027, 5),
        ended: DateTime(2026, 11, 12, 18),
      );
      expect(daysOf(ended, november), (2, 12));
      expect(daysOf(ended, december), null);
    });

    test('a system has no end, so it is left out', () {
      final gym = project(
        'a',
        from: DateTime(2026, 11, 2),
        kind: EffortKind.system,
      );
      expect(daysOf(gym, november), null);
    });

    test('a goal is marked on its target date, or on the day it was done', () {
      final goal = testGoals.first; // By June 1, 2027.
      final june = viewOf(DateTime(2027, 6), goals: testGoals).goals.single;
      expect((june.goal.id, june.day, june.isFinished), ('read', 1, false));
      final done = goal.finished(DateTime(2026, 12, 2, 20));
      final mark = viewOf(december, goals: [done]).goals.single;
      expect((mark.day, mark.isFinished), (2, true));
      expect(viewOf(DateTime(2027, 6), goals: [done]).goals, isEmpty);
    });

    test('knows its days with something done, its length and its theme', () {
      final view = viewOf(
        DateTime(2028, 2),
        history: [
          doneAt(DateTime(2028, 2, 1, 8)),
          doneAt(DateTime(2028, 2, 1, 21)),
          doneAt(DateTime(2028, 2, 29, 23, 59)),
          doneAt(DateTime(2028, 3)),
          doneAt(DateTime(2027, 2, 5)),
        ],
        themes: {'2028-02': 'Finish', '2028-03': 'Rest'},
      );
      expect(view.length, 29);
      expect(view.doneDays, {1, 29});
      expect(view.done, hasLength(3));
      expect(view.theme, 'Finish');
      expect(viewOf(january).theme, '');
    });

    test('its address can be read back, and others are refused', () {
      expect(monthKey(DateTime(2027, 3, 9)), '2027-03');
      expect(monthFromKey('2027-03'), DateTime(2027, 3));
      for (final wrong in ['2027-13', '2027-00', '2027', 'march', '2027-3']) {
        expect(monthFromKey(wrong), null, reason: wrong);
      }
    });

    test('a theme is one short line', () {
      expect(themeProblem(''), null);
      expect(themeProblem('a' * maxThemeLength), null);
      expect(themeProblem('a' * (maxThemeLength + 1)), contains('81'));
    });

    test('the first year is the year of the oldest thing', () {
      int first({List<DoneEntry> history = const []}) => firstYear(
        goals: testGoals,
        efforts: testEfforts,
        history: history,
        now: testNow,
      );
      expect(first(), 2026);
      expect(first(history: [doneAt(DateTime(2024, 5))]), 2024);
    });
  });

  group('on the screen', () {
    testWidgets('the year opens from Goals, and a month from the year', (
      tester,
    ) async {
      await pumpApp(tester, size: tall);
      await go(tester, '/goals');
      await tap(tester, find.text('Year'));
      expect(find.text('2026'), findsOneWidget);
      expect(find.byType(MonthRow), findsNWidgets(12));
      expect(find.text('Start a reading blog'), findsNWidgets(2));
      expect(find.text('Build a bookshelf, finished'), findsOneWidget);

      await tap(tester, find.byTooltip('Year after'));
      expect(find.text('2027'), findsOneWidget);
      expect(find.text('Read 12 geopolitics books'), findsOneWidget);
      await tap(tester, find.text('Jun'));
      expect(find.text('June 2027'), findsOneWidget);
      expect(find.textContaining('2 of 4 milestones'), findsOneWidget);
      await tap(tester, find.text('Read 12 geopolitics books'));
      expect(find.text('Edit goal'), findsOneWidget);
    });

    testWidgets('going back from a month keeps the year', (tester) async {
      await pumpApp(tester, size: tall);
      await go(tester, AppRoutes.year);
      await tap(tester, find.byTooltip('Year after'));
      await tap(tester, find.text('Jun'));
      await tap(tester, find.text('Year at a glance'));
      expect(find.text('2027'), findsOneWidget);
    });

    testWidgets('it looks back no further than the first thing', (
      tester,
    ) async {
      await pumpApp(tester, size: tall);
      await go(tester, AppRoutes.year);
      final before = tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(Icons.chevron_left),
          matching: find.byType(IconButton),
        ),
      );
      expect(before.onPressed, null);
    });

    testWidgets('a theme is kept, shown on Home, and can be taken away', (
      tester,
    ) async {
      final database = await pumpApp(tester, size: tall);
      await go(tester, AppRoutes.month(testToday));
      await tap(tester, find.text('Add a theme'));
      await tester.enterText(field('Theme'), '  Finish what I start ');
      await tap(tester, find.text('Save'));
      expect(find.text('Finish what I start'), findsOneWidget);
      expect(await Stores.months.record('2026-12').get(database), {
        'theme': 'Finish what I start',
      });

      await restart(tester, database);
      expect(
        find.textContaining('This month: Finish what I start'),
        findsOneWidget,
      );
      await go(tester, AppRoutes.year);
      expect(find.text('Finish what I start'), findsOneWidget);
      await tap(tester, find.text('Dec'));
      await tap(tester, find.text('Change theme'));
      await tester.enterText(field('Theme'), '');
      await tap(tester, find.text('Save'));
      expect(find.text('Add a theme'), findsOneWidget);
      expect(await Stores.months.count(database), 0);
    });

    testWidgets('a month shows its tasks, what was done, and its neighbours', (
      tester,
    ) async {
      await pumpApp(tester, size: tall);
      await go(tester, AppRoutes.month(testToday));
      expect(find.text('Try on walking boots'), findsOneWidget);
      expect(find.text('Call the library'), findsNothing);
      expect(find.text('1 thing on 1 day.'), findsOneWidget);
      await tap(tester, find.byTooltip('Month before'));
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('Milestone: Swim 1 km'), findsOneWidget);
      await tap(tester, find.byTooltip('Month after'));
      await tap(tester, find.byTooltip('Month after'));
      expect(find.text('January 2027'), findsOneWidget);
      expect(find.text('Nothing here yet'), findsOneWidget);
    });

    testWidgets('an address that is no month is explained', (tester) async {
      await pumpApp(tester, size: tall);
      await go(tester, '${AppRoutes.year}/2026-15');
      expect(find.text('This is not a month'), findsOneWidget);
    });

    testWidgets('a full month counts what it does not name', (tester) async {
      await pumpApp(
        tester,
        size: tall,
        database: await memoryDatabase(
          efforts: [
            for (var i = 0; i < 6; i++)
              project('$i', from: DateTime(2026, 12, 1, 9, i)),
          ],
        ),
      );
      await go(tester, AppRoutes.year);
      expect(find.text('And 2 more'), findsOneWidget);
      await tap(tester, find.text('Dec'));
      expect(find.text('Project 5'), findsOneWidget);
    });

    testWidgets('a screen reader hears each month as one button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester, size: tall);
      await go(tester, AppRoutes.year);
      expect(
        find.bySemanticsLabel(
          'November 2026, 5 days with something done, 2 projects',
        ),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    for (final size in [const Size(320, 568), const Size(1440, 900)]) {
      testWidgets('fits ${size.width} wide with large text', (tester) async {
        final database = await memoryDatabase(
          goals: [
            ...testGoals,
            testGoals.last.finished(DateTime(2026, 12, 30)),
          ],
          tasks: testTasks,
          efforts: [
            ...testEfforts,
            project(
              'A very long name that has no room at the end of the month',
              from: DateTime(2026, 11, 30),
              ended: DateTime(2026, 11, 30, 12),
            ),
          ],
        );
        await Stores.months.record('2026-12').put(database, {
          'theme': 'A long theme ' * 6,
        });
        await pumpApp(tester, size: size, textScale: 2, database: database);
        await go(tester, AppRoutes.year);
        await go(tester, AppRoutes.month(testToday));
        expect(tester.takeException(), null);
      });
    }
  });
}
