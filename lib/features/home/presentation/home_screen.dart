import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/destinations.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_states.dart';
import '../domain/greeting.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    return AshuPage(
      title: greetingFor(now),
      subtitle: MaterialLocalizations.of(context).formatFullDate(now),
      children: [
        AshuEmptyState(
          icon: Icons.wb_sunny_outlined,
          title: 'Nothing planned for today',
          message:
              'Your focus, tasks and schedule will show here once you have '
              'a goal to work towards.',
          action: AshuButton.secondary(
            label: 'Go to goals',
            onPressed: () => context.go(Destination.goals.path),
          ),
        ),
      ],
    );
  }
}
