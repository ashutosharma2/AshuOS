import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/destinations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_chip.dart';
import '../../../core/widgets/ashu_dialogs.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_progress_bar.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../core/widgets/ashu_text_field.dart';

/// Every token and part in one place, to check them by eye.
class DesignGalleryScreen extends StatefulWidget {
  const DesignGalleryScreen({super.key});

  @override
  State<DesignGalleryScreen> createState() => _DesignGalleryScreenState();
}

class _DesignGalleryScreenState extends State<DesignGalleryScreen> {
  bool _chipOn = true;
  String _typed = '';

  static const _colors = <(String, Color)>[
    ('Background', AppColors.background),
    ('Surface', AppColors.surfacePrimary),
    ('Surface 2', AppColors.surfaceSecondary),
    ('Elevated', AppColors.surfaceElevated),
    ('Hover', AppColors.surfaceHover),
    ('Border', AppColors.border),
    ('Text', AppColors.textPrimary),
    ('Secondary', AppColors.textSecondary),
    ('Muted', AppColors.textMuted),
    ('Emerald', AppColors.accent),
    ('Muted green', AppColors.accentMuted),
    ('Selected', AppColors.accentBackground),
    ('Error', AppColors.danger),
    ('Gold', AppColors.gold),
  ];

  static const _text = <(String, TextStyle)>[
    ('Build the life you envision', AppText.hero),
    ('Page title', AppText.pageTitle),
    ('Section title', AppText.sectionTitle),
    ('Card title', AppText.cardTitle),
    ('Body text, for reading.', AppText.body),
    ('Secondary text, for support.', AppText.secondary),
    ('Due 12 December, 18:30', AppText.metadata),
    ('1,850 m', AppText.metric),
  ];

  @override
  Widget build(BuildContext context) => AshuPage(
    title: 'Design system',
    subtitle: 'Examples only. Nothing here is your data.',
    leading: AshuButton.quiet(
      label: 'Profile',
      icon: Icons.arrow_back,
      onPressed: () => context.go(Destination.profile.path),
    ),
    children: [
      const AshuSectionHeader(title: 'Colours'),
      Wrap(
        spacing: AppSpacing.small,
        runSpacing: AppSpacing.standard,
        children: [for (final (name, color) in _colors) _Swatch(name, color)],
      ),
      const SizedBox(height: AppSpacing.major),
      const AshuSectionHeader(title: 'Text'),
      for (final (sample, style) in _text)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.small),
          child: Text(sample, style: style),
        ),
      const SizedBox(height: AppSpacing.section),
      const AshuSectionHeader(title: 'Buttons'),
      Wrap(
        spacing: AppSpacing.small,
        runSpacing: AppSpacing.small,
        children: [
          AshuButton.primary(label: 'Primary', onPressed: () {}),
          AshuButton.secondary(
            label: 'Secondary',
            icon: Icons.add,
            onPressed: () {},
          ),
          AshuButton.quiet(label: 'Quiet', onPressed: () {}),
          const AshuButton.primary(label: 'Off', onPressed: null),
          AshuButton.primary(label: 'Saving', busy: true, onPressed: () {}),
          AshuIconButton(
            icon: Icons.more_horiz,
            label: 'More',
            onPressed: () {},
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.major),
      const AshuSectionHeader(title: 'Fields'),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxReading),
        child: AshuTextField(
          label: 'Goal name',
          hint: 'Read 12 geopolitics books',
          helper: 'Up to 20 characters in this example.',
          error: _typed.length > 20
              ? 'That is ${_typed.length} characters. Shorten it to 20.'
              : null,
          onChanged: (value) => setState(() => _typed = value),
        ),
      ),
      const SizedBox(height: AppSpacing.major),
      const AshuSectionHeader(title: 'Cards, filters and progress'),
      AshuCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Example card', style: AppText.cardTitle),
            const SizedBox(height: AppSpacing.standard),
            const AshuProgressBar(value: 0.58, label: 'Example progress'),
            const SizedBox(height: AppSpacing.standard),
            AshuChip(
              label: 'Physical',
              selected: _chipOn,
              onSelected: (on) => setState(() => _chipOn = on),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.major),
      const AshuSectionHeader(title: 'Dialogs and sheets'),
      Wrap(
        spacing: AppSpacing.small,
        runSpacing: AppSpacing.small,
        children: [
          AshuButton.secondary(
            label: 'Open dialog',
            onPressed: () => showAshuConfirm(
              context,
              title: 'Delete this example?',
              message: 'Nothing will really be deleted.',
              confirmLabel: 'Delete',
              destructive: true,
            ),
          ),
          AshuButton.secondary(
            label: 'Open sheet',
            onPressed: () => showAshuSheet<void>(
              context,
              title: 'Example sheet',
              builder: (_) => const Text(
                'Sheets hold short forms and choices.',
                style: AppText.body,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.major),
      const AshuSectionHeader(title: 'States'),
      const AshuEmptyState(
        icon: Icons.inbox_outlined,
        title: 'Empty',
        message: 'Shown when there is nothing here yet.',
      ),
      const SizedBox(height: AppSpacing.section),
      AshuErrorState(
        title: 'Could not load',
        message: 'Says what went wrong and what to do next.',
        onRetry: () {},
      ),
      const AshuLoadingState(),
    ],
  );
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.name, this.color);

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 96,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: color,
            borderRadius: AppRadii.card,
            border: Border.all(color: AppColors.border),
          ),
        ),
        const SizedBox(height: AppSpacing.micro),
        Text(name, style: AppText.metadata),
      ],
    ),
  );
}
