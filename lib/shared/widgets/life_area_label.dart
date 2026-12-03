import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../models/life_area.dart';

extension LifeAreaIcon on LifeArea {
  IconData get icon => switch (this) {
    LifeArea.physical => Icons.fitness_center_outlined,
    LifeArea.intellect => Icons.menu_book_outlined,
    LifeArea.discipline => Icons.schedule_outlined,
    LifeArea.expression => Icons.record_voice_over_outlined,
    LifeArea.creativity => Icons.brush_outlined,
    LifeArea.exploration => Icons.terrain_outlined,
    LifeArea.career => Icons.work_outline,
    LifeArea.financial => Icons.savings_outlined,
  };
}

/// An area of life, as an icon and its name.
class LifeAreaLabel extends StatelessWidget {
  const LifeAreaLabel(this.area, {super.key});

  final LifeArea area;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(area.icon, size: 15, color: AppColors.textMuted),
      const SizedBox(width: AppSpacing.micro),
      Flexible(child: Text(area.label, style: AppText.metadata)),
    ],
  );
}
