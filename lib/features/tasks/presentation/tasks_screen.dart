import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/destinations.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_chip.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/models/life_area.dart';
import '../domain/task.dart';
import '../domain/task_lists.dart';
import 'task_form.dart';
import 'task_list.dart';
import 'task_providers.dart';

/// Every task, to do or done, in one place.
class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  bool _showDone = false;
  LifeArea? _area;

  @override
  Widget build(BuildContext context) => AshuPage(
    title: 'All tasks',
    leading: AshuButton.quiet(
      label: 'Home',
      icon: Icons.arrow_back,
      onPressed: () => context.go(Destination.home.path),
    ),
    actions: [
      AshuButton.primary(
        label: 'Add task',
        icon: Icons.add,
        onPressed: () => addTask(context),
      ),
    ],
    children: [
      AshuAsync<List<Task>>(
        value: ref.watch(tasksProvider),
        what: 'your tasks',
        onRetry: () {
          reopenDatabase(ref);
          ref.invalidate(tasksProvider);
        },
        isEmpty: (tasks) => tasks.isEmpty,
        empty: const AshuEmptyState(
          icon: Icons.check_circle_outline,
          title: 'No tasks yet',
          message: 'A task is one clear thing to do.',
        ),
        builder: _content,
      ),
    ],
  );

  Widget _content(List<Task> tasks) {
    final found = _showDone
        ? doneTasks(tasks, area: _area)
        : openTasks(tasks, area: _area);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.compact,
          children: [
            for (final (done, label) in [(false, 'To do'), (true, 'Done')])
              AshuChip(
                label: label,
                selected: _showDone == done,
                onSelected: (_) => setState(() => _showDone = done),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.compact),
        Wrap(
          spacing: AppSpacing.compact,
          runSpacing: AppSpacing.compact,
          children: [
            for (final area in LifeArea.values)
              // An area without tasks is only offered while it is chosen.
              if (area == _area || tasks.any((task) => task.area == area))
                AshuChip(
                  label: area.label,
                  selected: _area == area,
                  onSelected: (on) => setState(() => _area = on ? area : null),
                ),
          ],
        ),
        const SizedBox(height: AppSpacing.large),
        if (found.isEmpty)
          AshuEmptyState(
            icon: Icons.check_circle_outline,
            title: _showDone ? 'Nothing done yet' : 'Nothing left to do',
            message: _area == null
                ? _showDone
                      ? 'Tasks you finish will show here.'
                      : 'Add a task when something comes up.'
                : 'There are no tasks here in ${_area!.label}.',
          )
        else
          TaskList(found),
      ],
    );
  }
}
