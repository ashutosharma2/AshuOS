import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_states.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) => const AshuPage(
    title: 'Habits',
    subtitle: 'The things you do again and again.',
    children: [
      AshuEmptyState(
        icon: Icons.repeat,
        title: 'No habits yet',
        message:
            'Habits such as reading or swimming will show here with their '
            'history. A missed day never counts against you.',
      ),
    ],
  );
}
