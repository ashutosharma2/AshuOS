import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/destinations.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_dialogs.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../core/widgets/ashu_text_field.dart';
import 'planner_providers.dart';

/// What is wrong with a key, or null when it looks right. Only a real plan
/// shows whether it works.
String? keyProblem(String value) {
  final key = value.trim();
  if (key.isEmpty) return 'Paste your key here.';
  if (!key.startsWith('sk-ant-') || key.length < 20 || key.contains(' ')) {
    return 'A key starts with sk-ant- and has no spaces.';
  }
  return null;
}

/// Where the person adds their own key, and reads what is sent.
class PlannerSettingsScreen extends ConsumerWidget {
  const PlannerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AshuPage(
    title: 'Goal plans',
    subtitle: 'Claude, an AI made by Anthropic, turns your goals into steps.',
    leading: AshuButton.quiet(
      label: 'Profile',
      icon: Icons.arrow_back,
      onPressed: () => context.go(Destination.profile.path),
    ),
    children: [
      if (!ref.watch(keyVaultProvider).isSupported)
        const AshuEmptyState(
          icon: Icons.lock_outline,
          title: 'Not on this device',
          message:
              'Only the iPhone and Mac apps have a safe place for your key.',
        )
      else
        AshuAsync<bool>(
          value: ref.watch(hasKeyProvider),
          what: 'your settings',
          onRetry: () => ref.invalidate(hasKeyProvider),
          builder: (hasKey) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasKey) const _Saved() else const _AddKey(),
              const SizedBox(height: AppSpacing.section),
              const _Facts(),
            ],
          ),
        ),
    ],
  );
}

class _Saved extends ConsumerWidget {
  const _Saved();

  @override
  Widget build(BuildContext context, WidgetRef ref) => AshuCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Your key is saved', style: AppText.cardTitle),
        const SizedBox(height: AppSpacing.micro),
        const Text(
          'Add a goal, and its plan is made by itself.',
          style: AppText.secondary,
        ),
        const SizedBox(height: AppSpacing.small),
        AshuButton.secondary(
          label: 'Remove key',
          onPressed: () async {
            final sure = await showAshuConfirm(
              context,
              title: 'Remove your key?',
              message:
                  'AshuOS stops making plans. Your goals stay. To switch the '
                  'key off for good, delete it in the Anthropic Console too.',
              confirmLabel: 'Remove',
              destructive: true,
            );
            if (sure && context.mounted) {
              await saveOrSay(
                context,
                ref.read(hasKeyProvider.notifier).remove(),
              );
            }
          },
        ),
      ],
    ),
  );
}

class _AddKey extends ConsumerStatefulWidget {
  const _AddKey();

  @override
  ConsumerState<_AddKey> createState() => _AddKeyState();
}

class _AddKeyState extends ConsumerState<_AddKey> {
  final _key = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _error = keyProblem(_key.text));
    if (_error != null) return;
    await saveOrSay(
      context,
      ref.read(hasKeyProvider.notifier).save(_key.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AshuTextField(
        label: 'Your key',
        hint: 'sk-ant-…',
        controller: _key,
        error: _error,
        isSecret: true,
        onSubmitted: (_) => _save(),
      ),
      const SizedBox(height: AppSpacing.standard),
      AshuButton.primary(label: 'Save key', onPressed: _save),
      const SizedBox(height: AppSpacing.section),
      const AshuSectionHeader(title: 'Where to get a key'),
      for (final (i, step) in const [
        'In your browser, open platform.claude.com and sign in.',
        'Under Billing, add a small amount of credit. Leave automatic top-up '
            'off, so it stops when that runs out.',
        'Under API keys, create a key named AshuOS and copy it.',
        'Paste it here. Never send it to anyone.',
      ].indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.compact),
          child: Text('${i + 1}. $step', style: AppText.body),
        ),
    ],
  );
}

class _Facts extends StatelessWidget {
  const _Facts();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const AshuSectionHeader(title: 'Good to know'),
      for (final fact in const [
        'What is sent: the goal’s title, why it matters and its area of life. '
            'Nothing else in AshuOS is sent.',
        'What it costs: about 5 to 10 US cents for each plan, from your own '
            'Anthropic account.',
        'Where your key is: in this device’s Keychain, never in AshuOS’s own '
            'data.',
        'Plans can be wrong. Nothing is saved until you choose it.',
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.compact),
          child: Text(fact, style: AppText.secondary),
        ),
    ],
  );
}
