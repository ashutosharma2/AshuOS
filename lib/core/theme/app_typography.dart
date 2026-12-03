import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// The type scale. Inter ships inside the app (ADR-001).
///
/// Every style sets its letter spacing, because a style that leaves it out
/// inherits wider spacing from the surrounding Material text.
abstract final class AppText {
  static const family = 'Inter';

  /// Inter's optical size for large text: tighter and more refined.
  static const _display = [FontVariation.opticalSize(32)];

  /// Digits that all take the same width, so numbers line up and do not jump.
  static const tabular = [FontFeature.tabularFigures()];

  static const hero = TextStyle(
    fontFamily: family,
    fontSize: 38,
    height: 1.15,
    letterSpacing: -0.8,
    fontWeight: FontWeight.w600,
    fontVariations: _display,
    color: AppColors.textPrimary,
  );
  static const pageTitle = TextStyle(
    fontFamily: family,
    fontSize: 27,
    height: 1.2,
    letterSpacing: -0.5,
    fontWeight: FontWeight.w600,
    fontVariations: _display,
    color: AppColors.textPrimary,
  );
  static const sectionTitle = TextStyle(
    fontFamily: family,
    fontSize: 17,
    height: 1.35,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const cardTitle = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 1.4,
    letterSpacing: 0,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const body = TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 1.55,
    letterSpacing: 0,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );
  static const secondary = TextStyle(
    fontFamily: family,
    fontSize: 13,
    height: 1.5,
    letterSpacing: 0,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static const label = TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 1.3,
    letterSpacing: 0,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );
  static const metadata = TextStyle(
    fontFamily: family,
    fontSize: 12,
    height: 1.4,
    letterSpacing: 0,
    fontWeight: FontWeight.w500,
    fontFeatures: tabular,
    color: AppColors.textMuted,
  );
  static const metric = TextStyle(
    fontFamily: family,
    fontSize: 32,
    height: 1.15,
    letterSpacing: -0.6,
    fontWeight: FontWeight.w600,
    fontVariations: _display,
    fontFeatures: tabular,
    color: AppColors.textPrimary,
  );
}
