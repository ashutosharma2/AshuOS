import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/moment.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../shared/utils/dates.dart';
import '../../tasks/domain/task_lists.dart';
import '../../tasks/presentation/task_providers.dart';
import 'plan_providers.dart';

/// Plans what is left of today for tomorrow, and lets the rest of today be:
/// nothing else is suggested until then. It can be undone.
Future<void> moveRest(
  BuildContext context,
  WidgetRef ref,
  TodayTasks today,
) async {
  final before = {for (final task in today.open) task.id: task.day!};
  final tomorrow = addDays(dateOnly(ref.read(momentProvider)), 1);
  final messenger = ScaffoldMessenger.of(context);
  // Undo can be tapped after leaving Home, so it uses the app's own context.
  final app = Navigator.of(context, rootNavigator: true).context;
  final tasks = ref.read(tasksProvider.notifier);
  final skips = ref.read(skipsProvider.notifier);

  // The day first: if that fails, no task has moved.
  Future<void> plan(Map<String, DateTime> days, {required bool closed}) async {
    await skips.closeDay(closed: closed);
    await tasks.planEach(days);
  }

  final moved = await saveOrSay(
    context,
    plan({for (final id in before.keys) id: tomorrow}, closed: true),
  );
  if (!moved) return;
  final count = before.length;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          '$count ${count == 1 ? 'task' : 'tasks'} moved to tomorrow.',
        ),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => saveOrSay(app, plan(before, closed: false)),
        ),
      ),
    );
}
