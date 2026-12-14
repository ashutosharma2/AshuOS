import 'dart:math';

import 'package:ashuos/core/theme/app_breakpoints.dart';
import 'package:ashuos/core/theme/app_colors.dart';
import 'package:ashuos/core/theme/app_typography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

double widthOf(String text, TextStyle style) => (TextPainter(
  text: TextSpan(text: text, style: style),
  textDirection: TextDirection.ltr,
)..layout()).width;

void main() {
  group('contrast', () {
    const readable = {
      'textPrimary': AppColors.textPrimary,
      'textSecondary': AppColors.textSecondary,
      'textMuted': AppColors.textMuted,
      'accent': AppColors.accent,
      'danger': AppColors.danger,
      'gold': AppColors.gold,
    };
    for (final MapEntry(:key, :value) in readable.entries) {
      test('$key is readable as small text on every surface', () {
        for (final surface in AppColors.surfaces) {
          expect(contrast(value, surface), greaterThanOrEqualTo(4.5));
        }
      });
    }

    test('text on emerald, selected and error fills is readable', () {
      expect(
        contrast(AppColors.accentForeground, AppColors.accent),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(AppColors.textPrimary, AppColors.accentBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(AppColors.textSecondary, AppColors.accentBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(AppColors.accentForeground, AppColors.danger),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('field outlines and chart greens are visible on every surface', () {
      for (final surface in AppColors.surfaces) {
        expect(
          contrast(AppColors.borderStrong, surface),
          greaterThanOrEqualTo(3),
        );
        expect(
          contrast(AppColors.accentMuted, surface),
          greaterThanOrEqualTo(3),
        );
      }
    });
  });

  group('breakpoints', () {
    test('each edge belongs to the larger layout', () {
      expect(AppBreakpoints.forWidth(320), ScreenSize.mobile);
      expect(AppBreakpoints.forWidth(699.9), ScreenSize.mobile);
      expect(AppBreakpoints.forWidth(700), ScreenSize.tablet);
      expect(AppBreakpoints.forWidth(1079.9), ScreenSize.tablet);
      expect(AppBreakpoints.forWidth(1080), ScreenSize.desktop);
    });
  });

  group('Inter', () {
    setUpAll(loadInter);

    testWidgets('digits share one width in numbers', (tester) async {
      expect(
        widthOf('1111', AppText.metric),
        closeTo(widthOf('8888', AppText.metric), 0.01),
      );
      // Without the feature they differ, so the check above means something.
      const plain = TextStyle(fontFamily: 'Inter', fontSize: 32);
      expect(
        (widthOf('1111', plain) - widthOf('8888', plain)).abs(),
        greaterThan(1),
      );
    });

    testWidgets('weights come from the one font file', (tester) async {
      const regular = TextStyle(fontFamily: 'Inter', fontSize: 32);
      expect(
        widthOf('Build', regular.copyWith(fontWeight: FontWeight.w600)),
        greaterThan(widthOf('Build', regular)),
      );
    });
  });
}
