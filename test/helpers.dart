import 'dart:io';

import 'package:ashuos/app.dart';
import 'package:ashuos/core/theme/app_theme.dart';
import 'package:ashuos/core/utils/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Loads the real Inter file, so tests measure the font the app ships.
Future<void> loadInter() async {
  final bytes = File('assets/fonts/Inter.ttf').readAsBytesSync();
  final loader = FontLoader('Inter')
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
}

/// Starts the whole app at a given window size.
Future<void> pumpApp(
  WidgetTester tester, {
  required Size size,
  double textScale = 1,
  DateTime? now,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...overrides,
        clockProvider.overrideWithValue(
          () => now ?? DateTime(2026, 12, 3, 18, 30),
        ),
      ],
      child: const AshuApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Starts the whole app and draws one frame, for content that never arrives.
Future<void> pumpAppOnce(
  WidgetTester tester, {
  required List<Override> overrides,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...overrides,
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 3, 18, 30)),
      ],
      child: const AshuApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

/// Shows one widget in the app's theme.
Future<void> pumpPart(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(body: Center(child: child)),
  ),
);
