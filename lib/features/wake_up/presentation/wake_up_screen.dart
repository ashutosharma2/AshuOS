import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/destinations.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/both.dart';
import '../../../core/utils/moment.dart';
import '../../../core/widgets/ashu_async.dart';
import '../../../core/widgets/ashu_button.dart';
import '../../../core/widgets/ashu_card.dart';
import '../../../core/widgets/ashu_form.dart';
import '../../../core/widgets/ashu_page.dart';
import '../../../core/widgets/ashu_section_header.dart';
import '../../../core/widgets/ashu_states.dart';
import '../../../shared/utils/day_text.dart';
import '../../plan/presentation/plan_providers.dart';
import '../domain/wake_up.dart';
import 'wake_up_providers.dart';

/// When the morning notification comes, and what it says.
class WakeUpScreen extends ConsumerWidget {
  const WakeUpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AshuPage(
    title: 'Morning notification',
    subtitle: 'One a day, with where to start.',
    leading: AshuButton.quiet(
      label: 'Profile',
      icon: Icons.arrow_back,
      onPressed: () => context.go(Destination.profile.path),
    ),
    children: [
      if (!ref.watch(deviceAlertsProvider).isSupported)
        const AshuEmptyState(
          icon: Icons.notifications_off_outlined,
          title: 'Not on this device',
          message:
              'A notification can only come from the iPhone or Mac app for '
              'now.',
        )
      else
        AshuAsync<(WakeUpSettings, bool)>(
          value: both(
            ref.watch(wakeUpSettingsProvider),
            ref.watch(alertsAllowedProvider),
          ),
          what: 'your settings',
          onRetry: () {
            reopenDatabase(ref);
            ref
              ..invalidate(wakeUpSettingsProvider)
              ..invalidate(alertsAllowedProvider);
          },
          builder: (found) => _Settings(found.$1, allowed: found.$2),
        ),
    ],
  );
}

class _Settings extends ConsumerWidget {
  const _Settings(this.settings, {required this.allowed});

  final WakeUpSettings settings;
  final bool allowed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final time = TimeOfDay(hour: settings.hour, minute: settings.minute);

    void change(WakeUpSettings Function(WakeUpSettings now) change) =>
        saveOrSay(
          context,
          ref.read(wakeUpSettingsProvider.notifier).change(change),
        );

    Future<void> switchTo(bool on) async {
      if (on) {
        // The answer is shown below, so a no still leaves this switched on
        // and says what to do about it.
        final asked = ref.read(deviceAlertsProvider).askPermission();
        if (!await saveOrSay(context, asked)) return;
        ref.invalidate(alertsAllowedProvider);
      }
      change((now) => now.copyWith(isOn: on));
    }

    Future<void> chooseTime() async {
      final chosen = await showTimePicker(context: context, initialTime: time);
      if (chosen != null) {
        change((now) => now.copyWith(hour: chosen.hour, minute: chosen.minute));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AshuCard(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.micro),
          child: Column(
            children: [
              SwitchListTile(
                title: const Text(
                  'Tell me what to do each morning',
                  style: AppText.label,
                ),
                value: settings.isOn,
                onChanged: switchTo,
              ),
              if (settings.isOn) ...[
                const Divider(height: 1, color: AppColors.borderSubtle),
                ListTile(
                  title: const Text('Time', style: AppText.label),
                  trailing: Text(
                    time.format(context),
                    style: AppText.label.copyWith(color: AppColors.accent),
                  ),
                  onTap: chooseTime,
                ),
                const Divider(height: 1, color: AppColors.borderSubtle),
                SwitchListTile(
                  title: const Text(
                    'Show what to do when locked',
                    style: AppText.label,
                  ),
                  subtitle: const Text(
                    'Other people may see it on your locked screen.',
                    style: AppText.secondary,
                  ),
                  value: settings.showDetails,
                  onChanged: (on) =>
                      change((now) => now.copyWith(showDetails: on)),
                ),
              ],
            ],
          ),
        ),
        if (settings.isOn) ...[
          const SizedBox(height: AppSpacing.large),
          if (allowed) const _Next() else const _NotAllowed(),
        ],
      ],
    );
  }
}

/// Switched on here, but the device does not let it through.
class _NotAllowed extends ConsumerWidget {
  const _NotAllowed();

  @override
  Widget build(BuildContext context, WidgetRef ref) => AshuErrorState(
    title: 'Notifications are off for AshuOS',
    message:
        'Turn them on in your device’s settings, under Notifications, then '
        'come back here.',
    retryLabel: 'Open settings',
    onRetry: () =>
        saveOrSay(context, ref.read(deviceAlertsProvider).openSettings()),
  );
}

/// The next notification, exactly as it will come.
class _Next extends ConsumerWidget {
  const _Next();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      AshuAsync<(List<WakeUpMessage>, Object)>(
        value: both(
          ref.watch(wakeUpMessagesProvider),
          // Anything that went wrong while preparing it shows here too.
          ref.watch(wakeUpSyncProvider).whenData((_) => const Object()),
        ),
        what: 'the next notification',
        onRetry: () {
          retryPlan(ref);
          ref
            ..invalidate(wakeUpSettingsProvider)
            ..invalidate(wakeUpMessagesProvider)
            ..invalidate(wakeUpSyncProvider);
        },
        isEmpty: (found) => found.$1.isEmpty,
        empty: const AshuEmptyState(
          icon: Icons.notifications_none,
          title: 'Nothing to send yet',
          message:
              'Add a task or a goal first. A morning with nothing to say '
              'stays quiet.',
        ),
        builder: (found) {
          final message = found.$1.first;
          final now = ref.watch(momentProvider);
          final time = TimeOfDay.fromDateTime(message.at).format(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AshuSectionHeader(
                title: '${dayText(context, message.at, now)} at $time',
              ),
              Container(
                padding: const EdgeInsets.all(AppSpacing.standard),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: AppRadii.largeCard,
                ),
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(message.title, style: AppText.cardTitle),
                      const SizedBox(height: 2),
                      Text(message.body, style: AppText.body),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.small),
              const Text(
                'It changes with your plan. If you don’t open AshuOS for a '
                'week, it stops.',
                style: AppText.secondary,
              ),
              const SizedBox(height: AppSpacing.standard),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AshuButton.secondary(
                  label: 'Try it in 10 seconds',
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final sent = await saveOrSay(
                      context,
                      ref.read(deviceAlertsProvider).tryOut(message),
                    );
                    if (sent) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Coming in 10 seconds. Lock your screen to see it '
                            'there.',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
              if (defaultTargetPlatform == TargetPlatform.iOS) ...[
                const SizedBox(height: AppSpacing.large),
                const Text(
                  'Using Sleep Focus? Let AshuOS through in its settings, or '
                  'choose a time just after it ends.',
                  style: AppText.secondary,
                ),
              ],
            ],
          );
        },
      );
}
