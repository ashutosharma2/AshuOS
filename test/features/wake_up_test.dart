import 'package:ashuos/core/router/app_router.dart';
import 'package:ashuos/core/router/destinations.dart';
import 'package:ashuos/features/goals/domain/goal.dart';
import 'package:ashuos/features/plan/domain/day_plan.dart';
import 'package:ashuos/features/tasks/domain/task.dart';
import 'package:ashuos/features/wake_up/data/local_wake_up_repository.dart';
import 'package:ashuos/features/wake_up/domain/wake_up.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast.dart' show Database;

import '../fixtures.dart';
import '../helpers.dart';

final morning = DateTime(2026, 12, 4, 7);

DayPlan planWith(List<Task> tasks, [List<Goal> goals = const []]) => DayPlan(
  tasks: tasks,
  goals: goals,
  efforts: const [],
  habits: const [],
  history: const [],
  skipped: const {},
  now: morning,
);

(String, String)? text(DayPlan plan, {bool showDetails = true}) {
  final message = messageFor(plan, morning, showDetails: showDetails);
  return message == null ? null : (message.title, message.body);
}

/// Saved data with the notification already switched on.
Future<Database> switchedOn({
  List<Task>? tasks,
  WakeUpSettings settings = const WakeUpSettings(isOn: true),
}) async {
  final database = await memoryDatabase(
    tasks: tasks ?? [testTask('a', title: 'Pack a bag', day: testToday)],
  );
  await LocalWakeUpRepository(database).save(settings);
  return database;
}

void main() {
  setUpAll(loadInter);

  group('when it comes', () {
    const settings = WakeUpSettings(hour: 7, minute: 30);

    test('seven mornings, from the next one', () {
      final times = comingMornings(settings, DateTime(2026, 12, 28, 18));
      expect(times, hasLength(7));
      expect(times.first, DateTime(2026, 12, 29, 7, 30));
      expect(times.last, DateTime(2027, 1, 4, 7, 30));
    });

    test('this morning still counts when it is early', () {
      expect(
        comingMornings(settings, DateTime(2026, 12, 3, 5)).first,
        DateTime(2026, 12, 3, 7, 30),
      );
      expect(
        comingMornings(settings, DateTime(2026, 12, 3, 7, 30)).first,
        DateTime(2026, 12, 4, 7, 30),
        reason: 'never a time that has already come',
      );
    });
  });

  group('what it says', () {
    Task planned(String id, {int? minutes, bool first = false}) => testTask(
      id,
      day: DateTime(2026, 12, 4),
      minutes: minutes,
      isPriority: first,
    );

    test('one task', () {
      expect(text(planWith([planned('a', minutes: 45)])), (
        'Start with “Task a”',
        '1 thing today, about 45 min.',
      ));
    });

    test('several tasks, the one to do first in front', () {
      expect(text(planWith([planned('a'), planned('b', first: true)])), (
        'Start with “Task b”',
        'Then “Task a”. 2 things today.',
      ));
      expect(
        text(planWith([planned('a'), planned('b'), planned('c')]))!.$2,
        'Then “Task b” and “Task c”. 3 things today.',
      );
      expect(
        text(
          planWith([planned('a'), planned('b'), planned('c'), planned('d')]),
        )!.$2,
        'Then “Task b”, “Task c” and more. 4 things today.',
      );
    });

    test('a task left from the day before is still there', () {
      expect(
        text(planWith([testTask('a', day: testToday)]))!.$1,
        'Start with “Task a”',
      );
    });

    test('nothing planned: a suggestion, clearly a suggestion', () {
      expect(text(planWith([testTask('a')])), (
        'You could start with “Task a”',
        'On your list for any day. Open AshuOS to decide.',
      ));
      expect(
        text(planWith([], [testGoals[2]]))!.$1,
        'A small step for “Walk a three-day trek”?',
      );
    });

    test('nothing to say means no notification', () {
      expect(text(planWith([])), isNull);
      expect(text(planWith([]), showDetails: false), isNull);
      expect(
        text(planWith([testTask('a', day: DateTime(2026, 12, 9))])),
        isNull,
      );
    });

    test('what was done before breakfast is not named', () {
      final early = planned('a').finished(DateTime(2026, 12, 4, 5));
      expect(text(planWith([early, planned('b'), planned('c')])), (
        'Start with “Task b”',
        'Then “Task c”. 1 of 3 done.',
      ));
      expect(text(planWith([early])), isNull);
    });

    test('without details it gives nothing away', () {
      final (title, body) = text(
        planWith([planned('secret')]),
        showDetails: false,
      )!;
      expect(title, 'Your plan for today is ready');
      expect('$title $body', isNot(contains('secret')));
    });
  });

  test('settings start off, and are kept', () async {
    final repository = LocalWakeUpRepository(await memoryDatabase());
    expect(await repository.settings(), const WakeUpSettings());
    expect((await repository.settings()).isOn, isFalse);
    expect((await repository.settings()).isDecided, isFalse);
    const changed = WakeUpSettings(
      isOn: true,
      hour: 6,
      minute: 45,
      showDetails: false,
      isDecided: true,
    );
    await repository.save(changed);
    expect(await repository.settings(), changed);
  });

  testWidgets('nothing is prepared or asked until it is switched on', (
    tester,
  ) async {
    final alerts = FakeAlerts();
    await pumpApp(tester, size: tall, alerts: alerts);
    expect(alerts.prepared, isEmpty);
    expect(alerts.timesAsked, 0);
  });

  testWidgets('Home offers it, and turning it on leads to the time', (
    tester,
  ) async {
    final alerts = FakeAlerts(allowed: false);
    final database = await pumpApp(tester, size: tall, alerts: alerts);
    expect(find.text('Get your plan every morning?'), findsOneWidget);
    expect(alerts.timesAsked, 0, reason: 'offering is not asking');

    await tap(tester, find.text('Turn on'));
    expect(alerts.timesAsked, 1);
    expect(find.text('7:00 AM'), findsOneWidget);
    expect(find.text('Try it in 10 seconds'), findsOneWidget);
    expect(alerts.prepared, hasLength(7));

    await go(tester, Destination.home.path);
    expect(find.text('Get your plan every morning?'), findsNothing);
    await restart(tester, database);
    expect(find.text('Get your plan every morning?'), findsNothing);
  });

  testWidgets('no thanks means it is never offered again', (tester) async {
    final alerts = FakeAlerts();
    final database = await pumpApp(tester, size: tall, alerts: alerts);
    await tap(tester, find.text('No thanks'));
    expect(find.text('Get your plan every morning?'), findsNothing);
    expect(alerts.timesAsked, 0);
    expect(alerts.prepared, isEmpty);
    await restart(tester, database);
    expect(find.text('Get your plan every morning?'), findsNothing);
    expect(find.text('Good evening'), findsOneWidget);
  });

  testWidgets('it is offered, and can be tried, before anything is saved', (
    tester,
  ) async {
    final alerts = FakeAlerts();
    await pumpApp(
      tester,
      size: tall,
      alerts: alerts,
      database: await memoryDatabase(),
    );
    await tap(tester, find.text('Turn on'));
    expect(find.text('Nothing to send yet'), findsOneWidget);
    await tap(tester, find.text('Try it in 10 seconds'));
    expect(alerts.triedOut.single.title, 'AshuOS can reach you');
    expect(alerts.prepared, isEmpty, reason: 'mornings stay quiet');
  });

  testWidgets('a no to the device’s question still leads to the help', (
    tester,
  ) async {
    final alerts = FakeAlerts(allowed: false)..answer = false;
    await pumpApp(tester, size: tall, alerts: alerts);
    await tap(tester, find.text('Turn on'));
    expect(find.text('Notifications are off for AshuOS'), findsOneWidget);
  });

  testWidgets('a device that cannot do it is not offered it', (tester) async {
    await pumpApp(tester, size: tall, alerts: FakeAlerts(isSupported: false));
    expect(find.text('Get your plan every morning?'), findsNothing);
  });

  testWidgets('switching it on asks, prepares the mornings and shows the '
      'next one', (tester) async {
    final alerts = FakeAlerts(allowed: false);
    final database = await pumpApp(tester, size: tall, alerts: alerts);
    await go(tester, Destination.profile.path);
    await tap(tester, find.text('Morning notification'));
    expect(find.text('Time'), findsNothing);

    await tap(tester, find.text('Tell me what to do each morning'));
    expect(alerts.timesAsked, 1);
    expect(find.text('7:00 AM'), findsOneWidget);
    expect(find.text('Tomorrow at 7:00 AM'), findsOneWidget);
    expect(
      find.text('Start with “Write the essay introduction”'),
      findsOneWidget,
    );
    expect(alerts.prepared, hasLength(7));
    expect(alerts.prepared.first.at, DateTime(2026, 12, 4, 7));
    expect(
      alerts.prepared.first.title,
      'Start with “Write the essay introduction”',
      reason: 'the page shows exactly what will be sent',
    );
    expect((await LocalWakeUpRepository(database).settings()).isOn, isTrue);
  });

  testWidgets('it follows the plan, from any screen', (tester) async {
    final alerts = FakeAlerts();
    await pumpApp(
      tester,
      size: tall,
      alerts: alerts,
      database: await switchedOn(),
    );
    expect(alerts.prepared.first.title, 'Start with “Pack a bag”');
    final before = alerts.timesPrepared;

    await tap(tester, tick('Pack a bag'));
    expect(alerts.prepared, isEmpty, reason: 'nothing is left to say');
    await tap(tester, tick('Pack a bag'));
    expect(alerts.prepared.first.title, 'Start with “Pack a bag”');
    expect(alerts.timesPrepared, before + 2);

    await go(tester, Destination.memories.path);
    await go(tester, Destination.home.path);
    expect(alerts.timesPrepared, before + 2, reason: 'nothing has changed');
  });

  testWidgets('a change that says nothing new leaves the device alone', (
    tester,
  ) async {
    final alerts = FakeAlerts();
    await pumpApp(
      tester,
      size: tall,
      alerts: alerts,
      database: await switchedOn(
        tasks: [
          testTask('a', title: 'Pack a bag', day: testToday),
          testTask('b', title: 'Renew the passport', day: DateTime(2027, 2)),
        ],
      ),
    );
    final before = alerts.timesPrepared;
    await go(tester, AppRoutes.tasks);
    await tap(tester, tick('Renew the passport'));
    expect(find.text('Renew the passport'), findsNothing, reason: 'it is done');
    expect(alerts.timesPrepared, before);
  });

  testWidgets('a task for a later day comes on that day', (tester) async {
    final alerts = FakeAlerts();
    await pumpApp(
      tester,
      size: tall,
      alerts: alerts,
      database: await switchedOn(
        tasks: [testTask('a', title: 'Trip', day: DateTime(2026, 12, 6))],
      ),
    );
    expect(
      [for (final message in alerts.prepared) message.at.day],
      [6, 7, 8, 9, 10],
    );
  });

  testWidgets('skipping today does not silence tomorrow', (tester) async {
    final alerts = FakeAlerts();
    await pumpApp(
      tester,
      size: tall,
      alerts: alerts,
      clock: () => DateTime(2026, 12, 3, 5),
      database: await switchedOn(tasks: [testTask('a')]),
    );
    expect(alerts.prepared.first.at.day, 3);
    await tap(tester, find.text('Not today'));
    expect(alerts.prepared.first.at.day, 4);
    expect(alerts.prepared, hasLength(6));
  });

  testWidgets('the time can be changed, and details hidden', (tester) async {
    final alerts = FakeAlerts();
    final database = await switchedOn();
    await pumpApp(tester, size: tall, alerts: alerts, database: database);
    await go(tester, AppRoutes.wakeUp);

    await tap(tester, find.text('7:00 AM'));
    await tap(tester, find.byTooltip('Switch to text input mode'));
    await tester.enterText(find.byType(TextField).first, '6');
    await tester.enterText(find.byType(TextField).last, '15');
    await tap(tester, find.text('OK'));
    expect(find.text('Tomorrow at 6:15 AM'), findsOneWidget);
    expect(alerts.prepared.first.at, DateTime(2026, 12, 4, 6, 15));

    await tap(tester, find.text('Show what to do when locked'));
    expect(alerts.prepared.first.title, 'Your plan for today is ready');

    await restart(tester, database);
    await go(tester, AppRoutes.wakeUp);
    expect(find.text('Tomorrow at 6:15 AM'), findsOneWidget);
    expect(find.text('Your plan for today is ready'), findsOneWidget);
  });

  testWidgets('switching it off takes back every notification', (tester) async {
    final alerts = FakeAlerts();
    await pumpApp(
      tester,
      size: tall,
      alerts: alerts,
      database: await switchedOn(),
    );
    expect(alerts.prepared, isNotEmpty);
    await go(tester, AppRoutes.wakeUp);
    await tap(tester, find.text('Tell me what to do each morning'));
    expect(alerts.prepared, isEmpty);
    expect(find.text('Time'), findsNothing);
  });

  testWidgets('a no from the device is explained, and noticed when it '
      'changes', (tester) async {
    var now = testNow;
    final alerts = FakeAlerts(allowed: false)..answer = false;
    await pumpApp(
      tester,
      size: tall,
      alerts: alerts,
      clock: () => now,
      database: await memoryDatabase(tasks: testTasks),
    );
    await go(tester, AppRoutes.wakeUp);
    await tap(tester, find.text('Tell me what to do each morning'));
    expect(find.text('Notifications are off for AshuOS'), findsOneWidget);
    expect(alerts.prepared, isEmpty);
    await tap(tester, find.text('Open settings'));
    expect(alerts.timesOpenedSettings, 1);

    // Allowed in the device's settings, then back to the app.
    alerts.allowed = true;
    now = now.add(const Duration(minutes: 1));
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text('Tomorrow at 7:00 AM'), findsOneWidget);
    expect(alerts.prepared, hasLength(7));
  });

  testWidgets('it can be tried out', (tester) async {
    final alerts = FakeAlerts();
    await pumpApp(
      tester,
      size: tall,
      alerts: alerts,
      database: await switchedOn(),
    );
    await go(tester, AppRoutes.wakeUp);
    await tap(tester, find.text('Try it in 10 seconds'));
    expect(alerts.triedOut.single.title, 'Start with “Pack a bag”');
    expect(find.textContaining('Coming in 10 seconds.'), findsOneWidget);
  });

  testWidgets(
    'only an iPhone gets the tip about Sleep Focus',
    (tester) async {
      await pumpApp(tester, size: tall, database: await switchedOn());
      await go(tester, AppRoutes.wakeUp);
      expect(
        find.textContaining('Sleep Focus'),
        defaultTargetPlatform == TargetPlatform.iOS
            ? findsOneWidget
            : findsNothing,
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  testWidgets('with nothing to say, the page says so', (tester) async {
    await pumpApp(
      tester,
      size: tall,
      database: await switchedOn(tasks: []),
    );
    await go(tester, AppRoutes.wakeUp);
    expect(find.text('Nothing to send yet'), findsOneWidget);
  });

  testWidgets('a device that cannot do it says so', (tester) async {
    final alerts = FakeAlerts(isSupported: false);
    await pumpApp(
      tester,
      size: tall,
      alerts: alerts,
      database: await switchedOn(),
    );
    await go(tester, AppRoutes.wakeUp);
    expect(find.text('Not on this device'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    expect(alerts.timesPrepared, 0);
  });

  testWidgets('a failure is shown on its page, and the app carries on', (
    tester,
  ) async {
    final alerts = FakeAlerts()..broken = true;
    await pumpApp(
      tester,
      size: tall,
      alerts: alerts,
      database: await switchedOn(),
    );
    expect(find.text('Start with “Pack a bag”'), findsOneWidget);
    await go(tester, AppRoutes.wakeUp);
    expect(find.text('Could not load the next notification'), findsOneWidget);
    alerts.broken = false;
    await tap(tester, find.text('Try again'));
    expect(find.text('Tomorrow at 7:00 AM'), findsOneWidget);
    expect(alerts.prepared, hasLength(7));
  });

  for (final size in [const Size(320, 568), const Size(1440, 900)]) {
    testWidgets('the page fits at ${size.width} wide with large text', (
      tester,
    ) async {
      await pumpApp(
        tester,
        size: size,
        textScale: 2,
        database: await switchedOn(tasks: testTasks),
      );
      await go(tester, AppRoutes.wakeUp);
      expect(tester.takeException(), isNull);
    });
  }
}
