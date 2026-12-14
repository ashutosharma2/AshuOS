import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_form.dart';
import 'wake_up_providers.dart';

/// Offers the morning notification on Home until the person says yes or no.
/// It is never offered twice.
class WakeUpOffer extends ConsumerWidget {
  const WakeUpOffer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(wakeUpSettingsProvider).value;
    if (settings == null ||
        settings.isDecided ||
        !ref.watch(deviceAlertsProvider).isSupported) {
      return const SizedBox.shrink();
    }
    final notifier = ref.read(wakeUpSettingsProvider.notifier);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.large),
      child: AshuCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Get your plan every morning?',
              style: AppText.cardTitle,
            ),
            const SizedBox(height: AppSpacing.micro),
            const Text(
              'One notification when you wake up, with where to start.',
              style: AppText.secondary,
            ),
            const SizedBox(height: AppSpacing.small),
            Wrap(
              spacing: AppSpacing.compact,
              children: [
                AshuButton.secondary(
                  label: 'Turn on',
                  onPressed: () async {
                    final router = GoRouter.of(context);
                    if (await saveOrSay(context, notifier.switchOn())) {
                      // The time is chosen there, and it can be tried out.
                      router.go(AppRoutes.wakeUp);
                    }
                  },
                ),
                AshuButton.quiet(
                  label: 'No thanks',
                  onPressed: () => saveOrSay(
                    context,
                    notifier.change((now) => now.copyWith(isOn: false)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
