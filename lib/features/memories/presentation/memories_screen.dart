import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_states.dart';

class MemoriesScreen extends StatelessWidget {
  const MemoriesScreen({super.key});

  @override
  Widget build(BuildContext context) => const AshuPage(
    title: 'Memories',
    subtitle: 'The places, people and moments worth keeping.',
    children: [
      AshuEmptyState(
        icon: Icons.photo_library_outlined,
        title: 'No memories yet',
        message:
            'Photos, adventures and reflections will show here in the order '
            'they happened.',
      ),
    ],
  );
}
