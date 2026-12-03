import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_states.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) => const AshuPage(
    title: 'Goals',
    subtitle: 'Where you want to go, and the steps that get you there.',
    children: [
      AshuEmptyState(
        icon: Icons.flag_outlined,
        title: 'No goals yet',
        message:
            'A goal turns a direction you care about into something you can '
            'finish. Adding goals is the next part to be built.',
      ),
    ],
  );
}
