import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_chip.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../core/widgets/ashu_text_field.dart';
import '../../../shared/models/life_area.dart';
import '../../../shared/widgets/life_area_label.dart';
import '../../../shared/widgets/sample_notice.dart';
import '../domain/memory.dart';
import 'memory_providers.dart';

class MemoriesScreen extends ConsumerWidget {
  const MemoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AshuPage(
    title: 'Memories',
    subtitle: 'The places, people and moments worth keeping.',
    children: [
      AshuAsync<List<Memory>>(
        value: ref.watch(memoriesProvider),
        what: 'your memories',
        onRetry: () => ref.invalidate(memoriesProvider),
        isEmpty: (memories) => memories.isEmpty,
        empty: const AshuEmptyState(
          icon: Icons.photo_library_outlined,
          title: 'No memories yet',
          message:
              'Photos, adventures and reflections will show here in the order '
              'they happened.',
        ),
        builder: _Timeline.new,
      ),
    ],
  );
}

class _Timeline extends StatefulWidget {
  const _Timeline(this.memories);

  final List<Memory> memories;

  @override
  State<_Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<_Timeline> {
  final _search = TextEditingController();
  LifeArea? _area;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() => setState(() {
    _search.clear();
    _area = null;
  });

  @override
  Widget build(BuildContext context) {
    final found = findMemories(
      widget.memories,
      query: _search.text,
      area: _area,
    );
    // Offer only the areas that have something in them.
    final areas = [
      for (final area in LifeArea.values)
        if (widget.memories.any((memory) => memory.area == area)) area,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SampleNotice(),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.maxReading),
          child: AshuTextField(
            label: 'Search',
            hint: 'A place, a word, a feeling',
            controller: _search,
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: AppSpacing.standard),
        Wrap(
          spacing: AppSpacing.compact,
          runSpacing: AppSpacing.micro,
          children: [
            for (final area in areas)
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
            icon: Icons.search_off,
            title: 'Nothing matches',
            message: 'Try fewer words, or show everything again.',
            action: AshuButton.secondary(
              label: 'Show everything',
              onPressed: _clear,
            ),
          )
        else
          for (final (i, memory) in found.indexed)
            _Entry(memory: memory, isLast: i == found.length - 1),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.memory, required this.isLast});

  final Memory memory;
  final bool isLast;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 36,
          child: Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accentBackground,
                ),
                child: Icon(
                  memory.area.icon,
                  size: 18,
                  color: AppColors.accent,
                ),
              ),
              if (!isLast)
                const Expanded(
                  child: VerticalDivider(width: 1, color: AppColors.border),
                ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.standard),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.large),
            child: AshuCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    MaterialLocalizations.of(context)
                        .formatShortDate(memory.date),
                    style: AppText.metadata,
                  ),
                  const SizedBox(height: AppSpacing.micro),
                  Text(memory.title, style: AppText.sectionTitle),
                  const SizedBox(height: AppSpacing.micro),
                  Text(memory.story, style: AppText.body),
                  if (memory.place != null) ...[
                    const SizedBox(height: AppSpacing.compact),
                    Row(
                      children: [
                        const Icon(
                          Icons.place_outlined,
                          size: 15,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: AppSpacing.micro),
                        Expanded(
                          child: Text(memory.place!, style: AppText.metadata),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
