import 'dart:developer';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/wake_up/presentation/wake_up_providers.dart';

class AshuApp extends ConsumerWidget {
  const AshuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keeps the morning notification up to date. A problem here must not stop
    // the app. The notification's own page shows it.
    ref.listen(wakeUpSyncProvider, (_, next) {
      if (next case AsyncError(:final error, :final stackTrace)) {
        log(
          'Could not prepare the morning notification.',
          error: error,
          stackTrace: stackTrace,
        );
      }
    });
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.surfacePrimary,
      ),
      child: MaterialApp.router(
        title: 'AshuOS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        darkTheme: AppTheme.dark,
        routerConfig: ref.watch(routerProvider),
      ),
    );
  }
}
