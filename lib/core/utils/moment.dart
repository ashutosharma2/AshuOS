import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/utils/dates.dart';
import 'clock.dart';

/// The time as the screens know it. It moves on when the app comes back to the
/// front and when a new day starts, so a morning never shows yesterday.
final momentProvider = NotifierProvider<MomentNotifier, DateTime>(
  MomentNotifier.new,
);

class MomentNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    void look() => state = ref.read(clockProvider)();

    final listener = AppLifecycleListener(onResume: look);
    // Looking every minute also works after the computer slept through
    // midnight. One timer set for midnight would fire hours late.
    final timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (dateOnly(ref.read(clockProvider)()) != dateOnly(state)) look();
    });
    ref
      ..onDispose(listener.dispose)
      ..onDispose(timer.cancel);
    return ref.watch(clockProvider)();
  }
}
